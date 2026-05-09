<?php
require_once '../config/cors.php';
require_once '../config/db.php';
require_once '../config/response.php';
require_once '../config/jwt_helper.php';

JWTHelper::requireRole('superadmin');
$db = getDB();

$status = $_GET['status'] ?? 'all';
$page   = max(1, (int)($_GET['page'] ?? 1));
$limit  = 20;
$offset = ($page - 1) * $limit;

$where = '1=1';
if ($status !== 'all') $where .= " AND b.status = '$status'";

$sql = "SELECT b.*, c.name AS car_name, c.brand,
               u.name AS user_name, u.email AS user_email, u.phone AS user_phone,
               a.name AS admin_name, a.email AS admin_email,
               (SELECT image_path FROM car_images WHERE car_id=c.id AND is_primary=1 LIMIT 1) AS car_image
        FROM bookings b
        JOIN cars c ON c.id = b.car_id
        JOIN users u ON u.id = b.user_id
        JOIN users a ON a.id = b.admin_id
        WHERE $where
        ORDER BY b.created_at DESC
        LIMIT $limit OFFSET $offset";

$rows = $db->query($sql)->fetch_all(MYSQLI_ASSOC);

$total = $db->query("SELECT COUNT(*) AS t FROM bookings b WHERE $where")->fetch_assoc()['t'];
$db->close();

sendSuccess([
    'bookings'    => $rows,
    'total'       => (int)$total,
    'page'        => $page,
    'total_pages' => ceil($total / $limit),
]);
