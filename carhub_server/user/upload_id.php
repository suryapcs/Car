<?php
require_once '../config/cors.php';
require_once '../config/db.php';
require_once '../config/response.php';
require_once '../config/jwt_helper.php';

$auth   = JWTHelper::requireRole('user');
$userId = $auth['user_id'];

if ($_SERVER['REQUEST_METHOD'] !== 'POST') sendError('Method not allowed', 405);

if (!isset($_FILES['id_proof'])) sendError('No file provided.');

$file    = $_FILES['id_proof'];
$allowed = ['image/jpeg','image/jpg','image/png','application/pdf'];
if (!in_array($file['type'], $allowed)) sendError('Only JPG, PNG, and PDF files are allowed.');
if ($file['size'] > 5 * 1024 * 1024) sendError('File must be less than 5MB.');

$uploadDir = __DIR__ . '/../uploads/id_proofs/';
if (!is_dir($uploadDir)) mkdir($uploadDir, 0755, true);

$ext      = pathinfo($file['name'], PATHINFO_EXTENSION);
$filename = 'id_' . $userId . '_' . time() . '.' . $ext;
$path     = $uploadDir . $filename;

if (!move_uploaded_file($file['tmp_name'], $path)) sendError('Upload failed.');

$db = getDB();
$relativePath = 'uploads/id_proofs/' . $filename;
$st = $db->prepare("UPDATE users SET id_proof=? WHERE id=?");
$st->bind_param('si', $relativePath, $userId);
$st->execute();
$st->close();
$db->close();

sendSuccess(['id_proof' => $relativePath], 'ID proof uploaded successfully.');
