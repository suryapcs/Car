<?php
require_once '../config/cors.php';
require_once '../config/db.php';
require_once '../config/response.php';
require_once '../config/jwt_helper.php';

$auth   = JWTHelper::requireRole('user');
$userId = $auth['user_id'];
$db     = getDB();
$method = $_SERVER['REQUEST_METHOD'];

// GET: list user bookings
if ($method === 'GET') {
    $status = $_GET['status'] ?? 'all';
    $where  = "b.user_id=$userId";
    if ($status !== 'all') $where .= " AND b.status='$status'";

    $sql = "SELECT b.*, c.name AS car_name, c.brand, c.location,
                   (SELECT image_path FROM car_images WHERE car_id=c.id AND is_primary=1 LIMIT 1) AS car_image,
                   u.name AS vendor_name, u.phone AS vendor_phone,
                   (SELECT id FROM reviews WHERE booking_id=b.id LIMIT 1) AS review_id,
                   (SELECT id FROM disputes WHERE booking_id=b.id LIMIT 1) AS dispute_id
            FROM bookings b
            JOIN cars c ON c.id=b.car_id
            JOIN users u ON u.id=b.admin_id
            WHERE $where
            ORDER BY b.created_at DESC";

    $rows = $db->query($sql)->fetch_all(MYSQLI_ASSOC);
    $db->close();
    sendSuccess($rows);
}

// PUT: cancel booking (user can cancel pending/confirmed)
if ($method === 'PUT') {
    $body      = getBody();
    $bookingId = (int)($body['booking_id'] ?? 0);
    $action    = $body['action']            ?? 'cancel';

    if (!$bookingId) sendError('booking_id required.');

    $st = $db->prepare("SELECT * FROM bookings WHERE id=? AND user_id=?");
    $st->bind_param('ii', $bookingId, $userId);
    $st->execute();
    $booking = $st->get_result()->fetch_assoc();
    $st->close();
    if (!$booking) sendError('Booking not found.', 404);

    if ($action === 'cancel') {
        if (!in_array($booking['status'], ['pending', 'confirmed'])) sendError('Cannot cancel this booking.');
        $db->query("UPDATE bookings SET status='cancelled', updated_at=NOW() WHERE id=$bookingId");
        $db->query("UPDATE cars SET status='available' WHERE id={$booking['car_id']}");
        notifyUser($db, $booking['admin_id'], 'Booking Cancelled', "A booking for your car has been cancelled by the user.", 'booking');
        $db->close();
        sendSuccess([], 'Booking cancelled.');
    }
    sendError('Invalid action.');
}

sendError('Method not allowed', 405);
