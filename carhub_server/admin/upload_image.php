<?php
require_once '../config/cors.php';
require_once '../config/db.php';
require_once '../config/response.php';
require_once '../config/jwt_helper.php';

$auth    = JWTHelper::requireRole('admin');
$adminId = $auth['user_id'];

if ($_SERVER['REQUEST_METHOD'] !== 'POST') sendError('Method not allowed', 405);

$carId     = (int)($_POST['car_id'] ?? 0);
$isPrimary = (int)($_POST['is_primary'] ?? 0);

if (!$carId) sendError('car_id is required.');
if (!isset($_FILES['image'])) sendError('No image file provided.');

$db = getDB();

// Verify car ownership
$st = $db->prepare("SELECT id FROM cars WHERE id=? AND admin_id=?");
$st->bind_param('ii', $carId, $adminId);
$st->execute();
$st->store_result();
if ($st->num_rows === 0) { $db->close(); sendError('Car not found.', 404); }
$st->close();

$file    = $_FILES['image'];
$allowed = ['image/jpeg','image/jpg','image/png','image/webp'];
if (!in_array($file['type'], $allowed)) sendError('Only JPG, PNG, and WebP images are allowed.');
if ($file['size'] > 5 * 1024 * 1024)   sendError('Image must be less than 5MB.');

$uploadDir = __DIR__ . '/../uploads/cars/';
if (!is_dir($uploadDir)) mkdir($uploadDir, 0755, true);

$ext      = pathinfo($file['name'], PATHINFO_EXTENSION);
$filename = 'car_' . $carId . '_' . time() . '_' . rand(100, 999) . '.' . $ext;
$path     = $uploadDir . $filename;

if (!move_uploaded_file($file['tmp_name'], $path)) sendError('Failed to upload image. Check directory permissions.');

// If primary, remove other primaries for this car
if ($isPrimary) {
    $db->query("UPDATE car_images SET is_primary=0 WHERE car_id=$carId");
}

$relativePath = 'uploads/cars/' . $filename;
$st2 = $db->prepare("INSERT INTO car_images (car_id, image_path, is_primary) VALUES (?,?,?)");
$st2->bind_param('isi', $carId, $relativePath, $isPrimary);
$st2->execute();
$imageId = $db->insert_id;
$st2->close();
$db->close();

sendSuccess(['image_id' => $imageId, 'image_path' => $relativePath], 'Image uploaded!', 201);
