<?php
require_once '../config/cors.php';
require_once '../config/db.php';
require_once '../config/response.php';
require_once '../config/jwt_helper.php';

// Public endpoint - no auth required
$db = getDB();

$search     = trim($_GET['search']   ?? '');
$location   = trim($_GET['location'] ?? '');
$minPrice   = (float)($_GET['min_price'] ?? 0);
$maxPrice   = (float)($_GET['max_price'] ?? 99999);
$fuel       = $_GET['fuel_type']    ?? '';
$trans      = $_GET['transmission'] ?? '';
$seats      = (int)($_GET['seats']  ?? 0);
$startDate  = $_GET['start_date']   ?? '';
$endDate    = $_GET['end_date']     ?? '';
$sortBy     = $_GET['sort_by']      ?? 'price_asc'; // price_asc | price_desc | rating | newest

$where = "c.is_active=1 AND c.status='available' AND ap.approval_status='approved' AND u.status='active'";

if ($search)   $where .= " AND (c.name LIKE '%$search%' OR c.brand LIKE '%$search%')";
if ($location) $where .= " AND c.location LIKE '%$location%'";
if ($minPrice) $where .= " AND c.price_per_day >= $minPrice";
if ($maxPrice < 99999) $where .= " AND c.price_per_day <= $maxPrice";
if ($fuel)     $where .= " AND c.fuel_type='$fuel'";
if ($trans)    $where .= " AND c.transmission='$trans'";
if ($seats)    $where .= " AND c.seats >= $seats";

// Exclude cars already booked in the selected date range
if ($startDate && $endDate) {
    $where .= " AND c.id NOT IN (
        SELECT car_id FROM bookings
        WHERE status IN ('confirmed','delivered')
          AND NOT (end_date < '$startDate' OR start_date > '$endDate')
    )";
}

$orderMap = [
    'price_asc'  => 'c.price_per_day ASC',
    'price_desc' => 'c.price_per_day DESC',
    'rating'     => 'avg_rating DESC',
    'newest'     => 'c.created_at DESC',
];
$order = $orderMap[$sortBy] ?? 'c.price_per_day ASC';

$sql = "SELECT c.*, u.name AS vendor_name,
               ap.business_name, ap.address AS vendor_address,
               (SELECT image_path FROM car_images WHERE car_id=c.id AND is_primary=1 LIMIT 1) AS primary_image,
               COALESCE((SELECT AVG(rating) FROM reviews WHERE car_id=c.id), 0) AS avg_rating,
               (SELECT COUNT(*) FROM reviews WHERE car_id=c.id) AS review_count
        FROM cars c
        JOIN users u ON u.id=c.admin_id
        JOIN admin_profiles ap ON ap.user_id=c.admin_id
        WHERE $where
        ORDER BY $order";

$rows = $db->query($sql)->fetch_all(MYSQLI_ASSOC);
$db->close();
sendSuccess($rows);
