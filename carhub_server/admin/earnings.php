<?php
require_once '../config/cors.php';
require_once '../config/db.php';
require_once '../config/response.php';
require_once '../config/jwt_helper.php';

$auth    = JWTHelper::requireRole('admin');
$adminId = $auth['user_id'];
$db      = getDB();

$period = $_GET['period'] ?? 'all'; // all | month | week | year

$dateFilter = '';
if ($period === 'month') $dateFilter = "AND MONTH(b.created_at)=MONTH(NOW()) AND YEAR(b.created_at)=YEAR(NOW())";
if ($period === 'week')  $dateFilter = "AND b.created_at >= DATE_SUB(NOW(), INTERVAL 7 DAY)";
if ($period === 'year')  $dateFilter = "AND YEAR(b.created_at)=YEAR(NOW())";

$summary = $db->query("
    SELECT COALESCE(SUM(admin_earning),0) AS total_earning,
           COALESCE(SUM(commission_amount),0) AS total_commission,
           COALESCE(SUM(total_amount),0) AS total_revenue,
           COUNT(*) AS paid_bookings
    FROM bookings b WHERE admin_id=$adminId AND payment_status='paid' $dateFilter
")->fetch_assoc();

// Monthly breakdown (last 12 months)
$monthlyRes = $db->query("
    SELECT DATE_FORMAT(created_at,'%b %Y') AS label,
           COALESCE(SUM(admin_earning),0) AS earning,
           COUNT(*) AS bookings
    FROM bookings
    WHERE admin_id=$adminId AND payment_status='paid'
      AND created_at >= DATE_SUB(NOW(), INTERVAL 12 MONTH)
    GROUP BY YEAR(created_at), MONTH(created_at)
    ORDER BY YEAR(created_at), MONTH(created_at)
");
$monthly = $monthlyRes->fetch_all(MYSQLI_ASSOC);

// Per-car earnings
$perCarRes = $db->query("
    SELECT c.name AS car_name, c.brand,
           COALESCE(SUM(b.admin_earning),0) AS earning,
           COUNT(b.id) AS trips
    FROM bookings b JOIN cars c ON c.id=b.car_id
    WHERE b.admin_id=$adminId AND b.payment_status='paid'
    GROUP BY b.car_id
    ORDER BY earning DESC
");
$perCar = $perCarRes->fetch_all(MYSQLI_ASSOC);

$db->close();
sendSuccess([
    'summary'    => $summary,
    'monthly'    => $monthly,
    'per_car'    => $perCar,
]);
