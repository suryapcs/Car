<?php
require_once '../config/cors.php';
require_once '../config/db.php';
require_once '../config/response.php';
require_once '../config/jwt_helper.php';

JWTHelper::requireRole('superadmin');
$db = getDB();

// Total users
$users = $db->query("SELECT COUNT(*) AS total FROM users WHERE role='user'")->fetch_assoc()['total'];
$admins = $db->query("SELECT COUNT(*) AS total FROM users WHERE role='admin'")->fetch_assoc()['total'];
$pendingAdmins = $db->query("SELECT COUNT(*) AS total FROM admin_profiles WHERE approval_status='pending'")->fetch_assoc()['total'];
$totalCars = $db->query("SELECT COUNT(*) AS total FROM cars WHERE is_active=1")->fetch_assoc()['total'];
$totalBookings = $db->query("SELECT COUNT(*) AS total FROM bookings")->fetch_assoc()['total'];
$openDisputes = $db->query("SELECT COUNT(*) AS total FROM disputes WHERE status='open'")->fetch_assoc()['total'];

// Total platform earnings (commission)
$earningsRow = $db->query("SELECT COALESCE(SUM(commission_amount),0) AS total FROM bookings WHERE payment_status='paid'")->fetch_assoc();
$totalEarnings = $earningsRow['total'];

// Monthly earnings (last 6 months)
$monthlyRes = $db->query("
    SELECT DATE_FORMAT(created_at,'%b %Y') AS month,
           COALESCE(SUM(commission_amount),0) AS commission,
           COALESCE(SUM(total_amount),0) AS revenue
    FROM bookings
    WHERE payment_status='paid' AND created_at >= DATE_SUB(NOW(), INTERVAL 6 MONTH)
    GROUP BY YEAR(created_at), MONTH(created_at)
    ORDER BY YEAR(created_at) ASC, MONTH(created_at) ASC
");
$monthly = [];
while ($row = $monthlyRes->fetch_assoc()) $monthly[] = $row;

// Booking status breakdown
$statusRes = $db->query("SELECT status, COUNT(*) AS cnt FROM bookings GROUP BY status");
$bookingStatus = [];
while ($row = $statusRes->fetch_assoc()) $bookingStatus[$row['status']] = (int)$row['cnt'];

// Current commission
$comm = $db->query("SELECT rate FROM commissions ORDER BY id DESC LIMIT 1")->fetch_assoc();

$db->close();
sendSuccess([
    'stats' => [
        'total_users'    => (int)$users,
        'total_admins'   => (int)$admins,
        'pending_admins' => (int)$pendingAdmins,
        'total_cars'     => (int)$totalCars,
        'total_bookings' => (int)$totalBookings,
        'open_disputes'  => (int)$openDisputes,
        'total_earnings' => (float)$totalEarnings,
        'commission_rate'=> $comm ? (float)$comm['rate'] : 10.0,
    ],
    'monthly_chart'  => $monthly,
    'booking_status' => $bookingStatus,
]);
