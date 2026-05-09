<?php
require_once '../config/cors.php';
require_once '../config/db.php';
require_once '../config/response.php';
require_once '../config/jwt_helper.php';

$auth    = JWTHelper::requireRole('admin');
$adminId = $auth['user_id'];
$db      = getDB();
$method  = $_SERVER['REQUEST_METHOD'];

if ($method === 'GET') {
    $status = $_GET['status'] ?? 'all';
    $where  = "b.admin_id=$adminId";
    if ($status !== 'all') $where .= " AND b.status='$status'";

    $sql = "SELECT b.*, c.name AS car_name, c.brand, c.price_per_day,
                   (SELECT image_path FROM car_images WHERE car_id=c.id AND is_primary=1 LIMIT 1) AS car_image,
                   u.name AS user_name, u.email AS user_email, u.phone AS user_phone, u.id_proof
            FROM bookings b
            JOIN cars c ON c.id=b.car_id
            JOIN users u ON u.id=b.user_id
            WHERE $where
            ORDER BY b.created_at DESC";

    $rows = $db->query($sql)->fetch_all(MYSQLI_ASSOC);
    $db->close();
    sendSuccess($rows);
}

if ($method === 'PUT') {
    $body      = getBody();
    $bookingId = (int)($body['booking_id'] ?? 0);
    $action    = $body['action'] ?? ''; // confirm|reject|delivered|returned
    $reason    = $body['reason'] ?? '';

    if (!$bookingId || !$action) sendError('booking_id and action are required.');

    // Verify booking belongs to this admin
    $st = $db->prepare("SELECT b.*, u.id AS uid, c.id AS cid FROM bookings b JOIN users u ON u.id=b.user_id JOIN cars c ON c.id=b.car_id WHERE b.id=? AND b.admin_id=?");
    $st->bind_param('ii', $bookingId, $adminId);
    $st->execute();
    $booking = $st->get_result()->fetch_assoc();
    $st->close();
    if (!$booking) sendError('Booking not found.', 404);

    $statusMap = [
        'confirm'   => ['from' => 'pending',   'to' => 'confirmed'],
        'reject'    => ['from' => 'pending',    'to' => 'rejected'],
        'delivered' => ['from' => 'confirmed',  'to' => 'delivered'],
        'returned'  => ['from' => 'delivered',  'to' => 'returned'],
    ];

    if (!array_key_exists($action, $statusMap)) sendError('Invalid action.');
    $expected = $statusMap[$action];
    if ($booking['status'] !== $expected['from']) sendError("Can only $action a {$expected['from']} booking.");

    $newStatus = $expected['to'];
    $st2 = $db->prepare("UPDATE bookings SET status=?, updated_at=NOW() WHERE id=?");
    $st2->bind_param('si', $newStatus, $bookingId);
    $st2->execute();
    $st2->close();

    // If rejected, make car available again
    if ($action === 'reject') {
        $db->query("UPDATE cars SET status='available' WHERE id={$booking['car_id']}");
    }
    // If returned, mark payment as paid & car available
    if ($action === 'returned') {
        $db->query("UPDATE bookings SET payment_status='paid' WHERE id=$bookingId");
        $db->query("UPDATE cars SET status='available' WHERE id={$booking['car_id']}");
        // Insert payment record
        $uid = $booking['uid']; $amt = $booking['total_amount']; $method = $booking['payment_method'];
        $txn = 'TXN' . strtoupper(uniqid());
        $db->query("INSERT INTO payments (booking_id,user_id,amount,method,transaction_id,status,paid_at) VALUES ($bookingId,$uid,$amt,'$method','$txn','completed',NOW())");
    }

    $msgs = [
        'confirm'   => ['Your booking has been confirmed!', 'booking'],
        'reject'    => ['Your booking was rejected by the vendor.', 'booking'],
        'delivered' => ['Your car has been delivered. Enjoy your trip!', 'booking'],
        'returned'  => ['Car returned successfully. Thank you!', 'booking'],
    ];
    notifyUser($db, $booking['uid'], "Booking $newStatus", $msgs[$action][0], 'booking');

    $db->close();
    sendSuccess([], "Booking $newStatus.");
}

sendError('Method not allowed', 405);
