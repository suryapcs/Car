<?php
require_once '../config/cors.php';
require_once '../config/db.php';
require_once '../config/response.php';
require_once '../config/jwt_helper.php';

$auth    = JWTHelper::requireRole('admin');
$adminId = $auth['user_id'];
$db      = getDB();
$method  = $_SERVER['REQUEST_METHOD'];

// ----------------------------------------------------------
// GET: list all cars of this admin
// ----------------------------------------------------------
if ($method === 'GET') {
    $carId = isset($_GET['id']) ? (int)$_GET['id'] : 0;

    if ($carId) {
        $st = $db->prepare("SELECT c.*, u.name AS admin_name FROM cars c JOIN users u ON u.id=c.admin_id WHERE c.id=? AND c.admin_id=?");
        $st->bind_param('ii', $carId, $adminId);
        $st->execute();
        $car = $st->get_result()->fetch_assoc();
        $st->close();
        if (!$car) sendError('Car not found.', 404);

        $images    = $db->query("SELECT * FROM car_images WHERE car_id=$carId")->fetch_all(MYSQLI_ASSOC);
        $reviews   = $db->query("SELECT r.*, u.name AS user_name FROM reviews r JOIN users u ON u.id=r.user_id WHERE r.car_id=$carId ORDER BY r.created_at DESC LIMIT 10")->fetch_all(MYSQLI_ASSOC);
        $avgRating = $db->query("SELECT AVG(rating) AS avg FROM reviews WHERE car_id=$carId")->fetch_assoc()['avg'];

        $db->close();
        sendSuccess(array_merge($car, [
            'images'     => $images,
            'reviews'    => $reviews,
            'avg_rating' => round((float)$avgRating, 1),
        ]));
    }

    $sql = "SELECT c.*,
                   (SELECT image_path FROM car_images WHERE car_id=c.id AND is_primary=1 LIMIT 1) AS primary_image,
                   (SELECT AVG(rating) FROM reviews WHERE car_id=c.id) AS avg_rating,
                   (SELECT COUNT(*) FROM bookings WHERE car_id=c.id) AS total_bookings
            FROM cars c WHERE c.admin_id=? ORDER BY c.created_at DESC";
    $st = $db->prepare($sql);
    $st->bind_param('i', $adminId);
    $st->execute();
    $rows = $st->get_result()->fetch_all(MYSQLI_ASSOC);
    $st->close();
    $db->close();
    sendSuccess($rows);
}

// ----------------------------------------------------------
// POST: add new car
// ----------------------------------------------------------
if ($method === 'POST') {
    $body     = getBody();
    $required = ['name','brand','model_year','fuel_type','transmission','seats','price_per_day','km_limit','extra_km_charge','location'];
    foreach ($required as $field) {
        if (empty($body[$field])) sendError("$field is required.");
    }

    $name     = $body['name'];
    $brand    = $body['brand'];
    $year     = (int)$body['model_year'];
    $fuel     = $body['fuel_type'];
    $trans    = $body['transmission'];
    $seats    = (int)$body['seats'];
    $price    = (float)$body['price_per_day'];
    $km       = (int)$body['km_limit'];
    $extra    = (float)$body['extra_km_charge'];
    $location = $body['location'];
    $desc     = $body['description'] ?? '';

    // Types: admin_id(i) name(s) brand(s) year(i) fuel(s) trans(s)
    //        seats(i) price(d) km(i) extra(d) location(s) desc(s) = 'isssissdidss'
    $st = $db->prepare(
        "INSERT INTO cars
            (admin_id, name, brand, model_year, fuel_type, transmission,
             seats, price_per_day, km_limit, extra_km_charge,
             location, description, status)
         VALUES (?,?,?,?,?,?,?,?,?,?,?,?,'available')"
    );
    $st->bind_param(
        'isssissdidss',
        $adminId, $name, $brand, $year,
        $fuel, $trans, $seats,
        $price, $km, $extra,
        $location, $desc
    );
    if (!$st->execute()) {
        sendError('Failed to add car: ' . $st->error, 500);
    }
    $carId = $db->insert_id;
    $st->close();
    $db->close();
    sendSuccess(['car_id' => $carId], 'Car added successfully!', 201);
}

// ----------------------------------------------------------
// PUT: update car
// ----------------------------------------------------------
if ($method === 'PUT') {
    $body  = getBody();
    $carId = (int)($body['car_id'] ?? 0);
    if (!$carId) sendError('car_id is required.');

    $st = $db->prepare("SELECT id FROM cars WHERE id=? AND admin_id=?");
    $st->bind_param('ii', $carId, $adminId);
    $st->execute();
    $st->store_result();
    if ($st->num_rows === 0) sendError('Car not found.', 404);
    $st->close();

    $fields  = ['name','brand','model_year','fuel_type','transmission','seats','price_per_day','km_limit','extra_km_charge','location','description','status'];
    $updates = [];
    $values  = [];
    foreach ($fields as $f) {
        if (isset($body[$f])) {
            $updates[] = "$f=?";
            $values[]  = $body[$f];
        }
    }
    if (empty($updates)) sendError('No fields to update.');

    $values[] = $carId;
    $values[] = $adminId;
    $sql      = "UPDATE cars SET " . implode(',', $updates) . " WHERE id=? AND admin_id=?";
    $st       = $db->prepare($sql);
    $types    = str_repeat('s', count($values));
    $st->bind_param($types, ...$values);
    $st->execute();
    $st->close();
    $db->close();
    sendSuccess([], 'Car updated.');
}

// ----------------------------------------------------------
// DELETE: deactivate car
// ----------------------------------------------------------
if ($method === 'DELETE') {
    $carId = (int)($_GET['id'] ?? 0);
    if (!$carId) sendError('Car ID required.');

    $st = $db->prepare("UPDATE cars SET is_active=0 WHERE id=? AND admin_id=?");
    $st->bind_param('ii', $carId, $adminId);
    $st->execute();
    $st->close();
    $db->close();
    sendSuccess([], 'Car removed.');
}

sendError('Method not allowed', 405);
