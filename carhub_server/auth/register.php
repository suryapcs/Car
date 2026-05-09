<?php
require_once '../config/cors.php';
require_once '../config/db.php';
require_once '../config/response.php';
require_once '../config/jwt_helper.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') sendError('Method not allowed', 405);

$body = getBody();
$name  = trim($body['name']  ?? '');
$email = trim($body['email'] ?? '');
$phone = trim($body['phone'] ?? '');
$pass  = $body['password']   ?? '';
$role  = $body['role']       ?? 'user'; // user | admin
$biz   = trim($body['business_name'] ?? '');
$addr  = trim($body['address']       ?? '');

if (!$name || !$email || !$phone || !$pass)         sendError('Name, email, phone and password are required.');
if (!filter_var($email, FILTER_VALIDATE_EMAIL))     sendError('Invalid email address.');
if (!in_array($role, ['user', 'admin']))             sendError('Invalid role.');
if (strlen($pass) < 6)                              sendError('Password must be at least 6 characters.');

$db = getDB();

// Duplicate check
$st = $db->prepare("SELECT id FROM users WHERE email = ?");
$st->bind_param('s', $email);
$st->execute();
$st->store_result();
if ($st->num_rows > 0) sendError('An account with this email already exists.');
$st->close();

$hash   = password_hash($pass, PASSWORD_BCRYPT);
$status = 'active'; // users are active immediately; admins also active but profile needs approval

$st = $db->prepare("INSERT INTO users (name, email, phone, password_hash, role, status) VALUES (?,?,?,?,?,?)");
$st->bind_param('ssssss', $name, $email, $phone, $hash, $role, $status);
$st->execute();
$userId = $db->insert_id;
$st->close();

if ($role === 'admin') {
    // Create admin profile with pending approval
    $st2 = $db->prepare("INSERT INTO admin_profiles (user_id, business_name, address, approval_status) VALUES (?,?,?,'pending')");
    $st2->bind_param('iss', $userId, $biz, $addr);
    $st2->execute();
    $st2->close();

    // Notify super admin (id=1) about new admin registration
    notifyUser($db, 1, 'New Vendor Registration', "$name has registered as a car vendor. Please review.", 'admin_registration');

    $db->close();
    sendSuccess(['user_id' => $userId, 'role' => 'admin', 'approval_status' => 'pending'],
        'Registration submitted. Waiting for Super Admin approval.', 201);
}

$token = JWTHelper::encode(['user_id' => $userId, 'role' => $role, 'name' => $name, 'email' => $email]);
$db->close();

sendSuccess([
    'user_id' => $userId,
    'name'    => $name,
    'email'   => $email,
    'phone'   => $phone,
    'role'    => $role,
    'token'   => $token
], 'Registration successful!', 201);
