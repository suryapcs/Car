<?php
require_once '../config/cors.php';
require_once '../config/db.php';
require_once '../config/response.php';
require_once '../config/jwt_helper.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') sendError('Method not allowed', 405);

$body  = getBody();
$email = trim($body['email']    ?? '');
$pass  = $body['password']      ?? '';

if (!$email || !$pass) sendError('Email and password are required.');

$db = getDB();

$st = $db->prepare("SELECT id, name, email, phone, password_hash, role, status, profile_pic FROM users WHERE email = ?");
$st->bind_param('s', $email);
$st->execute();
$result = $st->get_result();
$user   = $result->fetch_assoc();
$st->close();

if (!$user || !password_verify($pass, $user['password_hash'])) {
    $db->close();
    sendError('Invalid email or password.', 401);
}

if ($user['status'] === 'blocked') {
    $db->close();
    sendError('Your account has been blocked. Please contact support.', 403);
}

$extra = [];

if ($user['role'] === 'admin') {
    $st2 = $db->prepare("SELECT business_name, address, approval_status, rejection_reason FROM admin_profiles WHERE user_id = ?");
    $st2->bind_param('i', $user['id']);
    $st2->execute();
    $r2 = $st2->get_result();
    $profile = $r2->fetch_assoc();
    $st2->close();

    if ($profile) {
        $extra = $profile;
        if ($profile['approval_status'] === 'pending') {
            $db->close();
            $token = JWTHelper::encode([
                'user_id' => $user['id'], 'role' => 'admin', 'name' => $user['name'],
                'email' => $user['email'], 'approval_status' => 'pending'
            ]);
            sendSuccess(array_merge([
                'user_id'  => $user['id'],
                'name'     => $user['name'],
                'email'    => $user['email'],
                'phone'    => $user['phone'],
                'role'     => 'admin',
                'token'    => $token,
            ], $profile), 'Login successful. Awaiting Super Admin approval.');
        }
        if ($profile['approval_status'] === 'rejected') {
            $db->close();
            sendError('Your vendor account was rejected. Reason: ' . ($profile['rejection_reason'] ?? 'N/A'), 403);
        }
    }
}

$token = JWTHelper::encode([
    'user_id' => $user['id'],
    'role'    => $user['role'],
    'name'    => $user['name'],
    'email'   => $user['email'],
]);

$db->close();

sendSuccess(array_merge([
    'user_id'     => $user['id'],
    'name'        => $user['name'],
    'email'       => $user['email'],
    'phone'       => $user['phone'],
    'role'        => $user['role'],
    'profile_pic' => $user['profile_pic'],
    'token'       => $token,
], $extra), 'Login successful!');
