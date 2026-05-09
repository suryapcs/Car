<?php
require_once '../config/cors.php';
require_once '../config/db.php';
require_once '../config/response.php';
require_once '../config/jwt_helper.php';

JWTHelper::requireRole('superadmin');
$db     = getDB();
$method = $_SERVER['REQUEST_METHOD'];

if ($method === 'GET') {
    $search = '%' . ($_GET['search'] ?? '') . '%';
    $status = $_GET['status'] ?? 'all';

    $where = "role='user'";
    if ($status !== 'all') $where .= " AND status='$status'";
    $where .= " AND (name LIKE ? OR email LIKE ? OR phone LIKE ?)";

    $sql = "SELECT id, name, email, phone, status, profile_pic, id_proof, created_at,
                   (SELECT COUNT(*) FROM bookings WHERE user_id=u.id) AS booking_count,
                   (SELECT COALESCE(SUM(total_amount),0) FROM bookings WHERE user_id=u.id AND payment_status='paid') AS total_spent
            FROM users u
            WHERE $where
            ORDER BY created_at DESC";

    $st = $db->prepare($sql);
    $st->bind_param('sss', $search, $search, $search);
    $st->execute();
    $rows = $st->get_result()->fetch_all(MYSQLI_ASSOC);
    $st->close();
    $db->close();
    sendSuccess($rows);
}

if ($method === 'PUT') {
    $body   = getBody();
    $userId = (int)($body['user_id'] ?? 0);
    $action = $body['action'] ?? ''; // block | unblock

    if (!$userId || !$action) sendError('user_id and action are required.');

    $newStatus = $action === 'block' ? 'blocked' : 'active';
    $st = $db->prepare("UPDATE users SET status=? WHERE id=? AND role='user'");
    $st->bind_param('si', $newStatus, $userId);
    $st->execute();
    $st->close();

    $msg = $action === 'block' ? 'Your account has been blocked.' : 'Your account has been unblocked.';
    $title = $action === 'block' ? 'Account Blocked' : 'Account Unblocked';
    notifyUser($db, $userId, $title, $msg, $action);

    $db->close();
    sendSuccess([], ucfirst($action) . 'ed user successfully.');
}

sendError('Method not allowed', 405);
