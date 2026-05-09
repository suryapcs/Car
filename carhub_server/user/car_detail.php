<?php
require_once '../config/cors.php';
require_once '../config/db.php';
require_once '../config/response.php';
require_once '../config/jwt_helper.php';

// Car detail (public)
if ($_SERVER['REQUEST_METHOD'] !== 'GET') sendError('Method not allowed', 405);

$carId = (int)($_GET['id'] ?? 0);
if (!$carId) sendError('car_id required.');

$db = getDB();

$st = $db->prepare("SELECT c.*, u.name AS vendor_name, u.phone AS vendor_phone,
                           ap.business_name, ap.address AS vendor_address
                    FROM cars c
                    JOIN users u ON u.id=c.admin_id
                    JOIN admin_profiles ap ON ap.user_id=c.admin_id
                    WHERE c.id=? AND c.is_active=1");
$st->bind_param('i', $carId);
$st->execute();
$car = $st->get_result()->fetch_assoc();
$st->close();
if (!$car) sendError('Car not found.', 404);

$images = $db->query("SELECT * FROM car_images WHERE car_id=$carId")->fetch_all(MYSQLI_ASSOC);
$reviews = $db->query("SELECT r.rating, r.comment, r.created_at, u.name AS user_name, u.profile_pic FROM reviews r JOIN users u ON u.id=r.user_id WHERE r.car_id=$carId ORDER BY r.created_at DESC LIMIT 20")->fetch_all(MYSQLI_ASSOC);
$avgRating = $db->query("SELECT COALESCE(AVG(rating),0) AS avg, COUNT(*) AS cnt FROM reviews WHERE car_id=$carId")->fetch_assoc();

$db->close();
sendSuccess(array_merge($car, [
    'images'     => $images,
    'reviews'    => $reviews,
    'avg_rating' => round((float)$avgRating['avg'], 1),
    'review_count'=> (int)$avgRating['cnt'],
]));
