<?php
require_once '../config/cors.php';
require_once '../config/db.php';
require_once '../config/response.php';
require_once '../config/jwt_helper.php';

$auth = JWTHelper::requireRole('superadmin');
$db   = getDB();
$method = $_SERVER['REQUEST_METHOD'];

if ($method === 'GET') {
    $status = $_GET['status'] ?? 'all'; // all | pending | approved | rejected
    $search = '%' . ($_GET['search'] ?? '') . '%';

    $where = "u.role='admin'";
    if ($status !== 'all') $where .= " AND ap.approval_status = '$status'";
    $where .= " AND (u.name LIKE ? OR u.email LIKE ? OR u.phone LIKE ?)";

    $sql = "SELECT u.id, u.name, u.email, u.phone, u.status AS user_status, u.created_at,
                   ap.business_name, ap.address, ap.approval_status, ap.rejection_reason,
                   (SELECT COUNT(*) FROM cars WHERE admin_id=u.id AND is_active=1) AS car_count,
                   (SELECT COALESCE(SUM(admin_earning),0) FROM bookings WHERE admin_id=u.id AND payment_status='paid') AS total_earned
            FROM users u
            LEFT JOIN admin_profiles ap ON ap.user_id=u.id
            WHERE $where
            ORDER BY u.created_at DESC";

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
    $adminId = (int)($body['admin_id'] ?? 0);
    $action  = $body['action'] ?? ''; // approve | reject | block | unblock
    $reason  = $body['reason'] ?? '';

    if (!$adminId || !$action) sendError('admin_id and action are required.');

    // Get admin user
    $st = $db->prepare("SELECT id, name, email FROM users WHERE id=? AND role='admin'");
    $st->bind_param('i', $adminId);
    $st->execute();
    $admin = $st->get_result()->fetch_assoc();
    $st->close();
    if (!$admin) sendError('Admin not found.');

    if ($action === 'approve') {
        $st2 = $db->prepare("UPDATE admin_profiles SET approval_status='approved', rejection_reason=NULL WHERE user_id=?");
        $st2->bind_param('i', $adminId);
        $st2->execute();
        $st2->close();
        notifyUser($db, $adminId, 'Account Approved!', 'Your vendor account has been approved. You can now add cars and accept bookings.', 'approval');
        $db->close();
        sendSuccess([], 'Admin approved successfully.');
    }

    if ($action === 'reject') {
        $st2 = $db->prepare("UPDATE admin_profiles SET approval_status='rejected', rejection_reason=? WHERE user_id=?");
        $st2->bind_param('si', $reason, $adminId);
        $st2->execute();
        $st2->close();
        notifyUser($db, $adminId, 'Account Rejected', "Your vendor application was rejected. Reason: $reason", 'rejection');
        $db->close();
        sendSuccess([], 'Admin rejected.');
    }

    if ($action === 'block') {
        $st2 = $db->prepare("UPDATE users SET status='blocked' WHERE id=?");
        $st2->bind_param('i', $adminId);
        $st2->execute();
        $st2->close();
        notifyUser($db, $adminId, 'Account Blocked', 'Your account has been blocked by Super Admin.', 'block');
        $db->close();
        sendSuccess([], 'Admin blocked.');
    }

    if ($action === 'unblock') {
        $st2 = $db->prepare("UPDATE users SET status='active' WHERE id=?");
        $st2->bind_param('i', $adminId);
        $st2->execute();
        $st2->close();
        notifyUser($db, $adminId, 'Account Unblocked', 'Your account has been unblocked.', 'unblock');
        $db->close();
        sendSuccess([], 'Admin unblocked.');
    }

    sendError('Invalid action.');
}

sendError('Method not allowed', 405);
