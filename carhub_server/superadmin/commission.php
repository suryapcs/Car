<?php
require_once '../config/cors.php';
require_once '../config/db.php';
require_once '../config/response.php';
require_once '../config/jwt_helper.php';

$auth   = JWTHelper::requireRole('superadmin');
$db     = getDB();
$method = $_SERVER['REQUEST_METHOD'];

if ($method === 'GET') {
    $current = $db->query("SELECT rate, created_at FROM commissions ORDER BY id DESC LIMIT 1")->fetch_assoc();
    $history = $db->query("SELECT c.rate, c.created_at, u.name AS set_by FROM commissions c JOIN users u ON u.id=c.set_by ORDER BY c.id DESC LIMIT 10")->fetch_all(MYSQLI_ASSOC);
    $db->close();
    sendSuccess(['current_rate' => $current, 'history' => $history]);
}

if ($method === 'POST') {
    $body = getBody();
    $rate = (float)($body['rate'] ?? 0);

    if ($rate <= 0 || $rate > 100) sendError('Rate must be between 1 and 100.');

    $superAdminId = $auth['user_id'];
    $st = $db->prepare("INSERT INTO commissions (rate, set_by) VALUES (?, ?)");
    $st->bind_param('di', $rate, $superAdminId);
    $st->execute();
    $st->close();
    $db->close();
    sendSuccess(['rate' => $rate], "Commission rate set to $rate%.");
}

sendError('Method not allowed', 405);
