<?php
require_once '../config/cors.php';
require_once '../config/db.php';
require_once '../config/response.php';
require_once '../config/jwt_helper.php';

$auth   = JWTHelper::requireRole(['user', 'admin']);
$userId = $auth['user_id'];
$db     = getDB();

if ($_SERVER['REQUEST_METHOD'] !== 'POST') sendError('Method not allowed', 405);

$body        = getBody();
$bookingId   = (int)($body['booking_id'] ?? 0);
$description = trim($body['description'] ?? '');

if (!$bookingId || !$description) sendError('booking_id and description are required.');

// Verify booking involves this user
$st = $db->prepare("SELECT * FROM bookings WHERE id=? AND (user_id=? OR admin_id=?)");
$st->bind_param('iii', $bookingId, $userId, $userId);
$st->execute();
$booking = $st->get_result()->fetch_assoc();
$st->close();
if (!$booking) sendError('Booking not found.', 404);

// Check existing dispute
$exists = $db->query("SELECT id FROM disputes WHERE booking_id=$bookingId AND raised_by=$userId")->fetch_assoc();
if ($exists) sendError('You have already raised a dispute for this booking.');

$st2 = $db->prepare("INSERT INTO disputes (booking_id, raised_by, description) VALUES (?,?,?)");
$st2->bind_param('iis', $bookingId, $userId, $description);
$st2->execute();
$st2->close();

// Notify super admin
notifyUser($db, 1, 'New Dispute Filed', "A dispute has been raised for booking #$bookingId.", 'dispute');

$db->close();
sendSuccess([], 'Dispute submitted. Our team will review shortly.', 201);
