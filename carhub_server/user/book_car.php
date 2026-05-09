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
$carId     = (int)($body['car_id']     ?? 0);
$startDate = $body['start_date']       ?? '';
$endDate   = $body['end_date']         ?? '';
$payMethod = $body['payment_method']   ?? 'cash';
$notes     = $body['notes']            ?? '';

if (!$carId || !$startDate || !$endDate) sendError('car_id, start_date and end_date are required.');

$start = new DateTime($startDate);
$end   = new DateTime($endDate);
if ($end <= $start) sendError('end_date must be after start_date.');

$totalDays = $start->diff($end)->days;
if ($totalDays < 1) sendError('Minimum 1 day booking required.');

// Get car info
$st = $db->prepare("SELECT * FROM cars WHERE id=? AND is_active=1 AND status='available'");
$st->bind_param('i', $carId);
$st->execute();
$car = $st->get_result()->fetch_assoc();
$st->close();
if (!$car) sendError('Car is not available.');

// Check for date conflict
$conflict = $db->query("SELECT id FROM bookings WHERE car_id=$carId AND status IN ('confirmed','delivered')
    AND NOT (end_date < '$startDate' OR start_date > '$endDate')")->fetch_assoc();
if ($conflict) sendError('Car is already booked for the selected dates.');

// Get current commission rate
$comm = $db->query("SELECT rate FROM commissions ORDER BY id DESC LIMIT 1")->fetch_assoc();
$commRate  = $comm ? (float)$comm['rate'] : 10.0;

$totalAmount    = round($car['price_per_day'] * $totalDays, 2);
$commAmount     = round($totalAmount * $commRate / 100, 2);
$adminEarning   = round($totalAmount - $commAmount, 2);

$adminId = $car['admin_id'];

// car_id(i) user_id(i) admin_id(i) start_date(s) end_date(s)
// total_days(i) total_amount(d) commission_rate(d) commission_amount(d) admin_earning(d)
// payment_method(s) notes(s)  → 'iiissiddddss'
$st2 = $db->prepare("INSERT INTO bookings
    (car_id, user_id, admin_id, start_date, end_date, total_days,
     total_amount, commission_rate, commission_amount, admin_earning,
     payment_method, status, notes)
    VALUES (?,?,?,?,?,?, ?,?,?,?, ?,'pending',?)");
$st2->bind_param(
    'iiissiddddss',
    $carId, $userId, $adminId,
    $startDate, $endDate,
    $totalDays,
    $totalAmount, $commRate, $commAmount, $adminEarning,
    $payMethod, $notes
);
if (!$st2->execute()) {
    sendError('Booking insert failed: ' . $st2->error, 500);
}
$bookingId = $db->insert_id;
$st2->close();

// Mark car as booked
$db->query("UPDATE cars SET status='booked' WHERE id=$carId");

// Notify admin
notifyUser($db, $adminId, 'New Booking Request!', "You have a new booking request for {$car['name']}. Please confirm.", 'booking');

$db->close();
sendSuccess([
    'booking_id'       => $bookingId,
    'total_days'       => $totalDays,
    'total_amount'     => $totalAmount,
    'commission_rate'  => $commRate,
    'payment_method'   => $payMethod,
], 'Booking placed successfully! Waiting for vendor confirmation.', 201);
