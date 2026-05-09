<?php
require_once '../config/cors.php';
require_once '../config/db.php';
require_once '../config/response.php';
require_once '../config/jwt_helper.php';

$auth   = JWTHelper::requireRole('user');
$userId = $auth['user_id'];
$db     = getDB();
$method = $_SERVER['REQUEST_METHOD'];

// Simulate payment for a booking
if ($method === 'POST') {
    $body      = getBody();
    $bookingId = (int)($body['booking_id'] ?? 0);
    $method_   = $body['method']            ?? 'cash'; // cash|card|upi|wallet
    $cardName  = $body['card_name']         ?? '';
    $upiId     = $body['upi_id']            ?? '';

    if (!$bookingId) sendError('booking_id required.');

    $st = $db->prepare("SELECT * FROM bookings WHERE id=? AND user_id=?");
    $st->bind_param('ii', $bookingId, $userId);
    $st->execute();
    $booking = $st->get_result()->fetch_assoc();
    $st->close();

    if (!$booking) sendError('Booking not found.', 404);
    if ($booking['payment_status'] === 'paid') sendError('Already paid.');

    // Simulate payment processing (always succeeds)
    $txnId = 'CH' . strtoupper(substr(md5(uniqid()), 0, 12));

    $st2 = $db->prepare("INSERT INTO payments (booking_id,user_id,amount,method,transaction_id,status,paid_at) VALUES (?,?,?,?,?,'completed',NOW())");
    $st2->bind_param('iidss', $bookingId, $userId, $booking['total_amount'], $method_, $txnId);
    $st2->execute();
    $st2->close();

    $db->query("UPDATE bookings SET payment_status='paid', payment_method='$method_', updated_at=NOW() WHERE id=$bookingId");

    notifyUser($db, $booking['admin_id'], 'Payment Received', "Payment of ₹{$booking['total_amount']} received for booking #$bookingId.", 'payment');
    notifyUser($db, $userId, 'Payment Successful!', "Payment of ₹{$booking['total_amount']} confirmed. Transaction ID: $txnId", 'payment');

    $db->close();
    sendSuccess([
        'transaction_id' => $txnId,
        'amount'         => $booking['total_amount'],
        'method'         => $method_,
        'status'         => 'completed',
    ], 'Payment successful!');
}

sendError('Method not allowed', 405);
