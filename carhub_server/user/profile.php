<?php
require_once '../config/cors.php';
require_once '../config/db.php';
require_once '../config/response.php';
require_once '../config/jwt_helper.php';

$auth   = JWTHelper::requireRole('user');
$userId = $auth['user_id'];
$db     = getDB();
$method = $_SERVER['REQUEST_METHOD'];

if ($method === 'GET') {
    $st = $db->prepare("SELECT id, name, email, phone, profile_pic, id_proof, created_at FROM users WHERE id=?");
    $st->bind_param('i', $userId);
    $st->execute();
    $user = $st->get_result()->fetch_assoc();
    $st->close();

    // Notification count
    $unread = $db->query("SELECT COUNT(*) AS cnt FROM notifications WHERE user_id=$userId AND is_read=0")->fetch_assoc()['cnt'];
    $notifs = $db->query("SELECT * FROM notifications WHERE user_id=$userId ORDER BY created_at DESC LIMIT 20")->fetch_all(MYSQLI_ASSOC);

    $db->close();
    sendSuccess(array_merge($user ?? [], ['unread_notifications' => (int)$unread, 'notifications' => $notifs]));
}

if ($method === 'PUT') {
    $body = getBody();
    $name  = $body['name']  ?? '';
    $phone = $body['phone'] ?? '';

    $updates = []; $values = [];
    if ($name)  { $updates[] = 'name=?';  $values[] = $name; }
    if ($phone) { $updates[] = 'phone=?'; $values[] = $phone; }

    if (!empty($updates)) {
        $values[] = $userId;
        $st = $db->prepare("UPDATE users SET " . implode(',', $updates) . " WHERE id=?");
        $types = str_repeat('s', count($values));
        $st->bind_param($types, ...$values);
        $st->execute();
        $st->close();
    }
    $db->close();
    sendSuccess([], 'Profile updated.');
}

// Mark notifications read
if ($method === 'DELETE') {
    $db->query("UPDATE notifications SET is_read=1 WHERE user_id=$userId");
    $db->close();
    sendSuccess([], 'Notifications marked as read.');
}

sendError('Method not allowed', 405);
