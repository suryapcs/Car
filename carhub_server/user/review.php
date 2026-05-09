<?php
require_once '../config/cors.php';
require_once '../config/db.php';
require_once '../config/response.php';
require_once '../config/jwt_helper.php';

$auth   = JWTHelper::requireRole('user');
$userId = $auth['user_id'];
$db     = getDB();

if ($_SERVER['REQUEST_METHOD'] !== 'POST') sendError('Method not allowed', 405);

$body      = getBody();
$bookingId = (int)($body['booking_id'] ?? 0);
$rating    = (int)($body['rating']     ?? 0);
$comment   = trim($body['comment']     ?? '');

if (!$bookingId || $rating < 1 || $rating > 5) sendError('booking_id and valid rating (1-5) are required.');

// Verify booking belongs to user and is returned
$st = $db->prepare("SELECT * FROM bookings WHERE id=? AND user_id=? AND status='returned'");
$st->bind_param('ii', $bookingId, $userId);
$st->execute();
$booking = $st->get_result()->fetch_assoc();
$st->close();
if (!$booking) sendError('Can only review completed (returned) bookings.');

// Check if already reviewed
$exists = $db->query("SELECT id FROM reviews WHERE booking_id=$bookingId")->fetch_assoc();
if ($exists) sendError('You have already reviewed this booking.');

$st2 = $db->prepare("INSERT INTO reviews (booking_id,user_id,car_id,admin_id,rating,comment) VALUES (?,?,?,?,?,?)");
$st2->bind_param('iiiiss', $bookingId, $userId, $booking['car_id'], $booking['admin_id'], $rating, $comment);
$st2->execute();
$st2->close();

notifyUser($db, $booking['admin_id'], 'New Review!', "You received a $rating-star review for booking #$bookingId.", 'review');

$db->close();
sendSuccess([], 'Review submitted. Thank you!', 201);
