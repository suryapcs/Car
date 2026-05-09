<?php
require_once '../config/cors.php';
require_once '../config/db.php';
require_once '../config/response.php';
require_once '../config/jwt_helper.php';

JWTHelper::requireRole('superadmin');
$db = getDB();

$search   = '%' . ($_GET['search']   ?? '') . '%';
$location = '%' . ($_GET['location'] ?? '') . '%';
$status   = $_GET['status'] ?? 'all';

$where = "c.is_active = 1";
if ($status !== 'all') $where .= " AND c.status = '$status'";
$where .= " AND (c.name LIKE ? OR c.brand LIKE ? OR u.name LIKE ?)";
$where .= " AND c.location LIKE ?";

$sql = "SELECT c.*, u.name AS vendor_name, u.email AS vendor_email,
               (SELECT image_path FROM car_images WHERE car_id=c.id AND is_primary=1 LIMIT 1) AS primary_image,
               (SELECT AVG(rating) FROM reviews WHERE car_id=c.id) AS avg_rating,
               (SELECT COUNT(*) FROM bookings WHERE car_id=c.id) AS total_bookings
        FROM cars c
        JOIN users u ON u.id = c.admin_id
        WHERE $where
        ORDER BY c.created_at DESC";

$st = $db->prepare($sql);
$st->bind_param('ssss', $search, $search, $search, $location);
$st->execute();
$rows = $st->get_result()->fetch_all(MYSQLI_ASSOC);
$st->close();
$db->close();
sendSuccess($rows);
