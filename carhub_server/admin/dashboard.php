<?php
require_once '../config/cors.php';
require_once '../config/db.php';
require_once '../config/response.php';
require_once '../config/jwt_helper.php';

$auth    = JWTHelper::requireRole('admin');
$adminId = $auth['user_id'];
$db      = getDB();

$totalCars     = $db->query("SELECT COUNT(*) AS t FROM cars WHERE admin_id=$adminId AND is_active=1")->fetch_assoc()['t'];
$availableCars = $db->query("SELECT COUNT(*) AS t FROM cars WHERE admin_id=$adminId AND status='available' AND is_active=1")->fetch_assoc()['t'];
$pendingBooks  = $db->query("SELECT COUNT(*) AS t FROM bookings WHERE admin_id=$adminId AND status='pending'")->fetch_assoc()['t'];
$totalBookings = $db->query("SELECT COUNT(*) AS t FROM bookings WHERE admin_id=$adminId")->fetch_assoc()['t'];

$earning = $db->query("SELECT COALESCE(SUM(admin_earning),0) AS t FROM bookings WHERE admin_id=$adminId AND payment_status='paid'")->fetch_assoc()['t'];
$monthlyEarning = $db->query("SELECT COALESCE(SUM(admin_earning),0) AS t FROM bookings WHERE admin_id=$adminId AND payment_status='paid' AND MONTH(created_at)=MONTH(NOW()) AND YEAR(created_at)=YEAR(NOW())")->fetch_assoc()['t'];

// Monthly chart - last 6 months
$chartRes = $db->query("
    SELECT DATE_FORMAT(created_at,'%b') AS month, COALESCE(SUM(admin_earning),0) AS earning
    FROM bookings WHERE admin_id=$adminId AND payment_status='paid' AND created_at >= DATE_SUB(NOW(), INTERVAL 6 MONTH)
    GROUP BY YEAR(created_at), MONTH(created_at)
    ORDER BY YEAR(created_at) ASC, MONTH(created_at) ASC
");
$chart = $chartRes->fetch_all(MYSQLI_ASSOC);

// Recent bookings
$recentRes = $db->query("
    SELECT b.id, b.start_date, b.end_date, b.total_amount, b.status, b.payment_status,
           c.name AS car_name, u.name AS user_name, u.phone AS user_phone
    FROM bookings b
    JOIN cars c ON c.id=b.car_id
    JOIN users u ON u.id=b.user_id
    WHERE b.admin_id=$adminId
    ORDER BY b.created_at DESC LIMIT 5
");
$recent = $recentRes->fetch_all(MYSQLI_ASSOC);

$db->close();
sendSuccess([
    'stats' => [
        'total_cars'     => (int)$totalCars,
        'available_cars' => (int)$availableCars,
        'pending_bookings'=> (int)$pendingBooks,
        'total_bookings' => (int)$totalBookings,
        'total_earning'  => (float)$earning,
        'monthly_earning'=> (float)$monthlyEarning,
    ],
    'chart'           => $chart,
    'recent_bookings' => $recent,
]);
