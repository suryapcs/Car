<?php
require_once '../config/cors.php';
require_once '../config/db.php';
require_once '../config/response.php';
require_once '../config/jwt_helper.php';

$auth   = JWTHelper::requireRole('superadmin');
$db     = getDB();
$method = $_SERVER['REQUEST_METHOD'];

if ($method === 'GET') {
    $status = $_GET['status'] ?? 'all';
    $where  = $status !== 'all' ? "WHERE d.status='$status'" : '';

    $sql = "SELECT d.*, b.start_date, b.end_date, b.total_amount,
                   c.name AS car_name,
                   u.name AS raised_by_name, u.email AS raised_by_email,
                   r.name AS resolved_by_name
            FROM disputes d
            JOIN bookings b ON b.id=d.booking_id
            JOIN cars c ON c.id=b.car_id
            JOIN users u ON u.id=d.raised_by
            LEFT JOIN users r ON r.id=d.resolved_by
            $where
            ORDER BY d.created_at DESC";

    $rows = $db->query($sql)->fetch_all(MYSQLI_ASSOC);
    $db->close();
    sendSuccess($rows);
}

if ($method === 'PUT') {
    $body       = getBody();
    $disputeId  = (int)($body['dispute_id'] ?? 0);
    $resolution = trim($body['resolution'] ?? '');
    $status     = $body['status'] ?? 'resolved'; // in_review | resolved
    $adminId    = $auth['user_id'];

    if (!$disputeId || !$resolution) sendError('dispute_id and resolution are required.');

    $st = $db->prepare("UPDATE disputes SET status=?, resolution=?, resolved_by=?, updated_at=NOW() WHERE id=?");
    $st->bind_param('ssii', $status, $resolution, $adminId, $disputeId);
    $st->execute();
    $st->close();

    // Notify the dispute raiser
    $d = $db->query("SELECT raised_by FROM disputes WHERE id=$disputeId")->fetch_assoc();
    if ($d) notifyUser($db, $d['raised_by'], 'Dispute Update', "Your dispute has been $status. Resolution: $resolution", 'dispute');

    $db->close();
    sendSuccess([], 'Dispute updated.');
}

sendError('Method not allowed', 405);
