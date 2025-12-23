<?php

// Backend FitAI minimal en PHP natif (API JSON)
// Lancement de dev :
//   php -S localhost:8000 -t backend/public

// Enable CORS
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');
header('Content-Type: application/json; charset=utf-8');

// Handle preflight requests
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit();
}

$config = require __DIR__ . '/../config.php';

function get_pdo(array $config): PDO
{
    static $pdo = null;
    if ($pdo === null) {
        $pdo = new PDO($config['db_dsn'], $config['db_user'], $config['db_pass'], [
            PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        ]);
    }
    return $pdo;
}

function json_response($data, int $status = 200): void
{
    http_response_code($status);
    echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

function json_error(string $message, int $status = 400): void
{
    json_response(['error' => $message], $status);
}

function get_json_body(): array
{
    $raw = file_get_contents('php://input');
    if ($raw === false || $raw === '') {
        return [];
    }
    $data = json_decode($raw, true);
    if (!is_array($data)) {
        json_error('Invalid JSON body', 400);
    }
    return $data;
}

function generate_token(): string
{
    return bin2hex(random_bytes(32));
}

function get_auth_user(PDO $pdo): array
{
    $hdr = $_SERVER['HTTP_AUTHORIZATION'] ?? '';
    if (!str_starts_with($hdr, 'Bearer ')) {
        json_error('Missing or invalid Authorization header', 401);
    }
    $token = substr($hdr, 7);
    $stmt = $pdo->prepare('SELECT u.* FROM user_tokens t JOIN users u ON u.id = t.user_id WHERE t.token = ?');
    $stmt->execute([$token]);
    $user = $stmt->fetch();
    if (!$user) {
        json_error('Invalid token', 401);
    }
    return $user;
}

function require_role(array $user, array $allowedRoles): void
{
    $role = $user['role'] ?? 'athlete';
    if (!in_array($role, $allowedRoles, true)) {
        json_error('Forbidden', 403);
    }
}

function weekday_label(int $weekday): string
{
    // 1 = lundi, 7 = dimanche (comme dans ton AppState)
    return match ($weekday) {
        1 => 'Lundi',
        2 => 'Mardi',
        3 => 'Mercredi',
        4 => 'Jeudi',
        5 => 'Vendredi',
        6 => 'Samedi',
        7 => 'Dimanche',
        default => 'Jour ' . $weekday,
    };
}

$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';
$path   = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH);

$pdo = get_pdo($config);

// ROUTES
if ($path === '/api/auth/register' && $method === 'POST') {
    $data = get_json_body();
    $email    = trim($data['email'] ?? '');
    $password = (string)($data['password'] ?? '');

    if ($email === '' || $password === '') {
        json_error('email and password are required', 422);
    }

    $stmt = $pdo->prepare('SELECT id FROM users WHERE email = ?');
    $stmt->execute([$email]);
    if ($stmt->fetch()) {
        json_error('Email already used', 409);
    }

    $hash = password_hash($password, PASSWORD_BCRYPT);

    $pdo->beginTransaction();
    try {
        $stmt = $pdo->prepare('INSERT INTO users (email, password_hash) VALUES (?, ?)');
        $stmt->execute([$email, $hash]);
        $userId = (int)$pdo->lastInsertId();

        // profil par défaut
        $stmt = $pdo->prepare('INSERT INTO profiles (user_id, first_name, level, main_goal, sessions_per_week, session_duration_minutes) VALUES (?, ?, ?, ?, ?, ?)');
        $stmt->execute([$userId, 'Athlete', 'Intermediaire', 'Remise en forme', 3, 30]);

        $token = generate_token();
        $stmt  = $pdo->prepare('INSERT INTO user_tokens (user_id, token) VALUES (?, ?)');
        $stmt->execute([$userId, $token]);

        $pdo->commit();
    } catch (Throwable $e) {
        $pdo->rollBack();
        json_error('Registration failed', 500);
    }

    $role = 'athlete';

    json_response([
        'token' => $token,
        'user'  => [
            'id'    => $userId,
            'email' => $email,
            'role'  => $role,
        ],
    ], 201);
}

if ($path === '/api/auth/login' && $method === 'POST') {
    $data = get_json_body();
    $email    = trim($data['email'] ?? '');
    $password = (string)($data['password'] ?? '');

    if ($email === '' || $password === '') {
        json_error('email and password are required', 422);
    }

    $stmt = $pdo->prepare('SELECT * FROM users WHERE email = ?');
    $stmt->execute([$email]);
    $user = $stmt->fetch();
    if (!$user || !password_verify($password, $user['password_hash'])) {
        json_error('Invalid credentials', 401);
    }

    $token = generate_token();
    $stmt  = $pdo->prepare('INSERT INTO user_tokens (user_id, token) VALUES (?, ?)');
    $stmt->execute([$user['id'], $token]);

    json_response([
        'token' => $token,
        'user'  => [
            'id'    => (int)$user['id'],
            'email' => $user['email'],
            'role'  => $user['role'] ?? 'athlete',
        ],
    ]);
}

if ($path === '/api/profile' && $method === 'GET') {
    $user = get_auth_user($pdo);

    $stmt = $pdo->prepare('SELECT * FROM profiles WHERE user_id = ? LIMIT 1');
    $stmt->execute([$user['id']]);
    $profile = $stmt->fetch();
    if (!$profile) {
        json_error('Profile not found', 404);
    }

    $stmt = $pdo->prepare('SELECT name FROM profile_equipment WHERE profile_id = ?');
    $stmt->execute([$profile['id']]);
    $equipment = array_column($stmt->fetchAll(), 'name');

    $profile['equipment'] = $equipment;
    json_response($profile);
}

if ($path === '/api/profile' && $method === 'PUT') {
    $user = get_auth_user($pdo);
    $data = get_json_body();

    $firstName = trim($data['first_name'] ?? '');
    $level     = trim($data['level'] ?? '');
    $mainGoal  = trim($data['main_goal'] ?? '');
    $sessions  = (int)($data['sessions_per_week'] ?? 0);
    $duration  = (int)($data['session_duration_minutes'] ?? 0);
    $equipment = is_array($data['equipment'] ?? null) ? $data['equipment'] : [];

    if ($firstName === '' || $level === '' || $mainGoal === '' || $sessions <= 0 || $duration <= 0) {
        json_error('Invalid profile data', 422);
    }

    $stmt = $pdo->prepare('SELECT * FROM profiles WHERE user_id = ? LIMIT 1');
    $stmt->execute([$user['id']]);
    $profile = $stmt->fetch();
    if (!$profile) {
        json_error('Profile not found', 404);
    }

    $pdo->beginTransaction();
    try {
        $stmt = $pdo->prepare('UPDATE profiles SET first_name = ?, level = ?, main_goal = ?, sessions_per_week = ?, session_duration_minutes = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?');
        $stmt->execute([$firstName, $level, $mainGoal, $sessions, $duration, $profile['id']]);

        // reset equipment
        $pdo->prepare('DELETE FROM profile_equipment WHERE profile_id = ?')->execute([$profile['id']]);
        if (!empty($equipment)) {
            $ins = $pdo->prepare('INSERT INTO profile_equipment (profile_id, name) VALUES (?, ?)');
            foreach ($equipment as $name) {
                $name = trim((string)$name);
                if ($name !== '') {
                    $ins->execute([$profile['id'], $name]);
                }
            }
        }

        $pdo->commit();
    } catch (Throwable $e) {
        $pdo->rollBack();
        json_error('Failed to update profile', 500);
    }

    json_response(['status' => 'ok']);
}

if ($path === '/api/admin/users' && $method === 'GET') {
    $user = get_auth_user($pdo);
    require_role($user, ['admin']);

    $roleFilter = isset($_GET['role']) && $_GET['role'] !== '' ? (string)$_GET['role'] : null;
    $search     = isset($_GET['search']) ? trim((string)$_GET['search']) : '';

    $sql = 'SELECT u.id,
                   u.email,
                   u.role,
                   u.created_at,
                   COUNT(s.id) AS total_sessions,
                   COALESCE(SUM(s.duration_minutes), 0) AS total_minutes,
                   COALESCE(SUM(s.calories), 0) AS total_calories
            FROM users u
            LEFT JOIN sessions s ON s.user_id = u.id';

    $where  = [];
    $params = [];

    if ($roleFilter !== null) {
        $where[]  = 'u.role = ?';
        $params[] = $roleFilter;
    }

    if ($search !== '') {
        $where[]  = '(u.email LIKE ?)';
        $params[] = '%' . $search . '%';
    }

    if ($where) {
        $sql .= ' WHERE ' . implode(' AND ', $where);
    }

    $sql .= ' GROUP BY u.id, u.email, u.role, u.created_at
              ORDER BY u.created_at DESC';

    $stmt = $pdo->prepare($sql);
    $stmt->execute($params);
    $rows = $stmt->fetchAll() ?: [];

    json_response($rows);
}

if ($path === '/api/admin/users' && $method === 'POST') {
    $user = get_auth_user($pdo);
    require_role($user, ['admin']);

    $data     = get_json_body();
    $email    = trim($data['email'] ?? '');
    $password = (string)($data['password'] ?? '');
    $role     = isset($data['role']) ? (string)$data['role'] : 'athlete';

    if ($email === '' || $password === '') {
        json_error('email and password are required', 422);
    }

    $allowedRoles = ['athlete', 'coach', 'admin'];
    if (!in_array($role, $allowedRoles, true)) {
        json_error('invalid role', 422);
    }

    $stmt = $pdo->prepare('SELECT id FROM users WHERE email = ?');
    $stmt->execute([$email]);
    if ($stmt->fetch()) {
        json_error('Email already used', 409);
    }

    $hash = password_hash($password, PASSWORD_BCRYPT);

    $pdo->beginTransaction();
    try {
        $stmt = $pdo->prepare('INSERT INTO users (email, password_hash, role) VALUES (?, ?, ?)');
        $stmt->execute([$email, $hash, $role]);
        $userId = (int)$pdo->lastInsertId();

        $stmt = $pdo->prepare('INSERT INTO profiles (user_id, first_name, level, main_goal, sessions_per_week, session_duration_minutes) VALUES (?, ?, ?, ?, ?, ?)');
        $stmt->execute([$userId, 'Athlete', 'Intermediaire', 'Remise en forme', 3, 30]);

        $pdo->commit();
    } catch (Throwable $e) {
        $pdo->rollBack();
        json_error('Failed to create user', 500);
    }

    json_response([
        'id'    => $userId,
        'email' => $email,
        'role'  => $role,
    ], 201);
}

if ($path === '/api/admin/users/role' && $method === 'POST') {
    $user = get_auth_user($pdo);
    require_role($user, ['admin']);
    $data = get_json_body();

    $userId = (int)($data['user_id'] ?? 0);
    $role   = isset($data['role']) ? (string)$data['role'] : '';

    if ($userId <= 0 || $role === '') {
        json_error('user_id and role are required', 422);
    }

    $allowedRoles = ['athlete', 'coach', 'admin'];
    if (!in_array($role, $allowedRoles, true)) {
        json_error('invalid role', 422);
    }

    $stmt = $pdo->prepare('SELECT id, role FROM users WHERE id = ?');
    $stmt->execute([$userId]);
    $target = $stmt->fetch();
    if (!$target) {
        json_error('User not found', 404);
    }

    // Optionnel : empecher de se retirer soi-meme du role admin si c-est le seul
    if ((int)$target['id'] === (int)$user['id'] && $target['role'] === 'admin' && $role !== 'admin') {
        $stmt = $pdo->query('SELECT COUNT(*) AS c FROM users WHERE role = "admin"');
        $row  = $stmt->fetch();
        $countAdmins = (int)($row['c'] ?? 0);
        if ($countAdmins <= 1) {
            json_error('Cannot remove the last admin role from yourself', 422);
        }
    }

    $stmt = $pdo->prepare('UPDATE users SET role = ? WHERE id = ?');
    $stmt->execute([$role, $userId]);

    json_response(['status' => 'ok']);
}

if ($path === '/api/admin/stats/summary' && $method === 'GET') {
    $user = get_auth_user($pdo);
    require_role($user, ['admin']);

    $stmt = $pdo->query('SELECT COUNT(*) AS total_users FROM users');
    $totals = $stmt->fetch() ?: ['total_users' => 0];

    $stmt = $pdo->query('SELECT role, COUNT(*) AS c FROM users GROUP BY role');
    $byRole = $stmt->fetchAll() ?: [];
    $roles = [
        'athlete' => 0,
        'coach'   => 0,
        'admin'   => 0,
    ];
    foreach ($byRole as $r) {
        $role = $r['role'] ?? '';
        if (isset($roles[$role])) {
            $roles[$role] = (int)$r['c'];
        }
    }

    $stmt = $pdo->query('SELECT COUNT(*) AS total_sessions,
                                 COALESCE(SUM(duration_minutes),0) AS total_minutes,
                                 COALESCE(SUM(calories),0) AS total_calories
                          FROM sessions');
    $sessions = $stmt->fetch() ?: [
        'total_sessions' => 0,
        'total_minutes'  => 0,
        'total_calories' => 0,
    ];

    $since = (new DateTimeImmutable('now'))
        ->modify('-7 days')
        ->format('Y-m-d H:i:s');

    $stmt = $pdo->prepare('SELECT COUNT(*) AS sessions_last_7_days,
                                   COALESCE(SUM(duration_minutes),0) AS minutes_last_7_days,
                                   COALESCE(SUM(calories),0) AS calories_last_7_days,
                                   COUNT(DISTINCT user_id) AS active_athletes_last_7_days
                            FROM sessions
                            WHERE performed_at >= ?');
    $stmt->execute([$since]);
    $last7 = $stmt->fetch() ?: [
        'sessions_last_7_days'        => 0,
        'minutes_last_7_days'         => 0,
        'calories_last_7_days'        => 0,
        'active_athletes_last_7_days' => 0,
    ];

    json_response([
        'total_users'  => (int)$totals['total_users'],
        'roles'        => $roles,
        'sessions'     => [
            'total_sessions' => (int)$sessions['total_sessions'],
            'total_minutes'  => (int)$sessions['total_minutes'],
            'total_calories' => (int)$sessions['total_calories'],
        ],
        'last_7_days'  => [
            'sessions'        => (int)$last7['sessions_last_7_days'],
            'minutes'         => (int)$last7['minutes_last_7_days'],
            'calories'        => (int)$last7['calories_last_7_days'],
            'active_athletes' => (int)$last7['active_athletes_last_7_days'],
        ],
    ]);
}

if ($path === '/api/admin/stats/activity' && $method === 'GET') {
    $user = get_auth_user($pdo);
    require_role($user, ['admin']);

    $days = isset($_GET['days']) ? (int)$_GET['days'] : 7;
    if ($days < 1) {
        $days = 1;
    }
    if ($days > 60) {
        $days = 60;
    }

    $from = (new DateTimeImmutable('today'))
        ->modify('-' . ($days - 1) . ' days')
        ->format('Y-m-d 00:00:00');

    $stmt = $pdo->prepare('SELECT DATE(performed_at) AS day,
                                   COUNT(*) AS sessions,
                                   COALESCE(SUM(duration_minutes),0) AS minutes,
                                   COALESCE(SUM(calories),0) AS calories
                            FROM sessions
                            WHERE performed_at >= ?
                            GROUP BY DATE(performed_at)
                            ORDER BY day');
    $stmt->execute([$from]);
    $rows = $stmt->fetchAll() ?: [];

    json_response($rows);
}

if ($path === '/api/sessions' && $method === 'GET') {
    $user = get_auth_user($pdo);
    $stmt = $pdo->prepare('SELECT * FROM sessions WHERE user_id = ? ORDER BY performed_at DESC');
    $stmt->execute([$user['id']]);
    $sessions = $stmt->fetchAll();
    json_response($sessions);
}

if ($path === '/api/sessions' && $method === 'POST') {
    $user = get_auth_user($pdo);
    $data = get_json_body();

    $title     = trim((string)($data['custom_title'] ?? ''));
    $duration  = (int)($data['duration_minutes'] ?? 0);
    $calories  = (int)($data['calories'] ?? 0);
    $posture   = isset($data['posture_score']) ? (int)$data['posture_score'] : null;
    $reps      = isset($data['reps']) ? (int)$data['reps'] : null;
    $source    = trim((string)($data['source'] ?? 'mobile'));

    if ($duration <= 0 || $calories <= 0) {
        json_error('Invalid session data', 422);
    }

    $stmt = $pdo->prepare('INSERT INTO sessions (user_id, custom_title, duration_minutes, calories, posture_score, reps, source) VALUES (?, ?, ?, ?, ?, ?, ?)');
    $stmt->execute([
        $user['id'],
        $title !== '' ? $title : null,
        $duration,
        $calories,
        $posture,
        $reps,
        $source,
    ]);

    $id = (int)$pdo->lastInsertId();

    json_response(['id' => $id], 201);
}

if ($path === '/api/sessions/stats' && $method === 'GET') {
    $user = get_auth_user($pdo);

    $stmt = $pdo->prepare('SELECT COUNT(*) AS total_sessions, COALESCE(SUM(duration_minutes),0) AS total_minutes, COALESCE(SUM(calories),0) AS total_calories FROM sessions WHERE user_id = ?');
    $stmt->execute([$user['id']]);
    $row = $stmt->fetch() ?: ['total_sessions' => 0, 'total_minutes' => 0, 'total_calories' => 0];

    json_response($row);
}

if ($path === '/api/coach/athletes' && $method === 'GET') {
    $user = get_auth_user($pdo);
    require_role($user, ['coach', 'admin']);

    $sql = 'SELECT u.id,
                   u.email,
                   u.created_at,
                   COUNT(s.id) AS total_sessions,
                   MAX(s.performed_at) AS last_session_at,
                   COALESCE(SUM(s.duration_minutes), 0) AS total_minutes,
                   COALESCE(SUM(s.calories), 0) AS total_calories
            FROM users u
            LEFT JOIN sessions s ON s.user_id = u.id
            WHERE u.role = "athlete"
            GROUP BY u.id, u.email, u.created_at
            ORDER BY u.created_at DESC';

    $stmt = $pdo->query($sql);
    $rows = $stmt->fetchAll() ?: [];
    json_response($rows);
}

if (preg_match('#^/api/coach/athlete/(\d+)/profile$#', $path, $m) && $method === 'GET') {
    $user = get_auth_user($pdo);
    require_role($user, ['coach', 'admin']);
    $athleteId = (int)$m[1];

    $stmt = $pdo->prepare('SELECT id, email, role, created_at FROM users WHERE id = ? AND role = "athlete" LIMIT 1');
    $stmt->execute([$athleteId]);
    $athlete = $stmt->fetch();
    if (!$athlete) {
        json_error('Athlete not found', 404);
    }

    $stmt = $pdo->prepare('SELECT * FROM profiles WHERE user_id = ? LIMIT 1');
    $stmt->execute([$athleteId]);
    $profile = $stmt->fetch();
    if (!$profile) {
        json_error('Profile not found', 404);
    }

    $stmt = $pdo->prepare('SELECT name FROM profile_equipment WHERE profile_id = ?');
    $stmt->execute([$profile['id']]);
    $equipment = array_column($stmt->fetchAll(), 'name');

    $profile['equipment'] = $equipment;
    $profile['athlete'] = $athlete;

    json_response($profile);
}

if (preg_match('#^/api/coach/athlete/(\d+)/sessions/stats$#', $path, $m) && $method === 'GET') {
    $user = get_auth_user($pdo);
    require_role($user, ['coach', 'admin']);
    $athleteId = (int)$m[1];

    $stmt = $pdo->prepare('SELECT COUNT(*) AS total_sessions,
                                  COALESCE(SUM(duration_minutes),0) AS total_minutes,
                                  COALESCE(SUM(calories),0) AS total_calories,
                                  MAX(performed_at) AS last_session_at
                           FROM sessions
                           WHERE user_id = ?');
    $stmt->execute([$athleteId]);
    $row = $stmt->fetch() ?: [
        'total_sessions' => 0,
        'total_minutes'  => 0,
        'total_calories' => 0,
        'last_session_at'=> null,
    ];

    json_response($row);
}

if (preg_match('#^/api/coach/athlete/(\d+)/sessions$#', $path, $m) && $method === 'GET') {
    $user = get_auth_user($pdo);
    require_role($user, ['coach', 'admin']);
    $athleteId = (int)$m[1];

    $stmt = $pdo->prepare('SELECT * FROM sessions WHERE user_id = ? ORDER BY performed_at DESC');
    $stmt->execute([$athleteId]);
    $sessions = $stmt->fetchAll() ?: [];
    json_response($sessions);
}

if ($path === '/api/admin/exercises' && $method === 'GET') {
    $user = get_auth_user($pdo);
    require_role($user, ['admin']);
    $search = isset($_GET['search']) ? trim((string)$_GET['search']) : '';
    $focus  = isset($_GET['focus']) ? trim((string)$_GET['focus']) : '';

    $sql = 'SELECT * FROM exercises';
    $where = [];
    $params = [];

    if ($search !== '') {
        $where[] = 'name LIKE ?';
        $params[] = '%' . $search . '%';
    }

    if ($focus !== '') {
        $where[] = 'focus = ?';
        $params[] = $focus;
    }

    if ($where) {
        $sql .= ' WHERE ' . implode(' AND ', $where);
    }

    $sql .= ' ORDER BY created_at DESC, id DESC';

    $stmt = $pdo->prepare($sql);
    $stmt->execute($params);
    $rows = $stmt->fetchAll() ?: [];
    json_response($rows);
}

if ($path === '/api/admin/exercises' && $method === 'POST') {
    $user = get_auth_user($pdo);
    require_role($user, ['admin']);
    $data = get_json_body();

    $name         = trim($data['name'] ?? '');
    $defaultSets  = isset($data['default_sets']) ? (string)$data['default_sets'] : null;
    $focus        = isset($data['focus']) ? (string)$data['focus'] : null;
    $equipment    = isset($data['equipment_needed']) ? (string)$data['equipment_needed'] : null;
    $videoUrl     = isset($data['video_url']) ? (string)$data['video_url'] : null;

    if ($name === '') {
      json_error('name is required', 422);
    }

    $stmt = $pdo->prepare('INSERT INTO exercises (name, default_sets, focus, equipment_needed, video_url) VALUES (?, ?, ?, ?, ?)');
    $stmt->execute([$name, $defaultSets, $focus, $equipment, $videoUrl]);
    $id = (int)$pdo->lastInsertId();

    json_response(['id' => $id], 201);
}

if ($path === '/api/admin/workouts' && $method === 'GET') {
    $user = get_auth_user($pdo);
    require_role($user, ['admin']);

    $stmt = $pdo->query('SELECT * FROM workouts ORDER BY created_at DESC, id DESC');
    $workouts = $stmt->fetchAll() ?: [];

    foreach ($workouts as &$workout) {
        $stmtE = $pdo->prepare(
            'SELECT e.id, e.name, COALESCE(we.sets, e.default_sets) AS sets, e.focus, e.video_url
             FROM workout_exercises we
             JOIN exercises e ON e.id = we.exercise_id
             WHERE we.workout_id = ?
             ORDER BY we.position'
        );
        $stmtE->execute([$workout['id']]);
        $workout['exercises'] = $stmtE->fetchAll() ?: [];
    }
    unset($workout);

    json_response($workouts);
}

if ($path === '/api/admin/workouts' && $method === 'POST') {
    $user = get_auth_user($pdo);
    require_role($user, ['admin']);
    $data = get_json_body();

    $title     = trim($data['title'] ?? '');
    $intensity = isset($data['intensity']) ? (string)$data['intensity'] : null;
    $duration  = isset($data['default_duration']) ? (int)$data['default_duration'] : null;
    $calories  = isset($data['estimated_calories']) ? (int)$data['estimated_calories'] : null;
    $goalTag   = isset($data['goal_tag']) ? (string)$data['goal_tag'] : null;

    if ($title === '') {
        json_error('title is required', 422);
    }

    $pdo->beginTransaction();
    try {
        $stmt = $pdo->prepare('INSERT INTO workouts (title, intensity, default_duration, estimated_calories, goal_tag) VALUES (?, ?, ?, ?, ?)');
        $stmt->execute([$title, $intensity, $duration, $calories, $goalTag]);
        $workoutId = (int)$pdo->lastInsertId();

        $exercises = is_array($data['exercises'] ?? null) ? $data['exercises'] : [];
        if (!empty($exercises)) {
            $stmtIns = $pdo->prepare('INSERT INTO workout_exercises (workout_id, exercise_id, position, sets) VALUES (?, ?, ?, ?)');
            $position = 1;
            foreach ($exercises as $ex) {
                $exerciseId = (int)($ex['exercise_id'] ?? 0);
                if ($exerciseId <= 0) {
                    continue;
                }
                $sets = isset($ex['sets']) ? (string)$ex['sets'] : null;
                $stmtIns->execute([$workoutId, $exerciseId, $position, $sets]);
                $position++;
            }
        }

        $pdo->commit();
    } catch (Throwable $e) {
        $pdo->rollBack();
        json_error('Failed to create workout', 500);
    }

    json_response(['id' => $workoutId], 201);
}

if ($path === '/api/admin/program/assign' && $method === 'POST') {
    $user = get_auth_user($pdo);
    require_role($user, ['admin']);
    $data = get_json_body();

    $userId = (int)($data['user_id'] ?? 0);
    $days   = is_array($data['days'] ?? null) ? $data['days'] : [];

    if ($userId <= 0 || empty($days)) {
        json_error('user_id and days are required', 422);
    }

    $pdo->beginTransaction();
    try {
        $pdo->prepare('DELETE FROM program_days WHERE user_id = ?')->execute([$userId]);

        $stmt = $pdo->prepare('INSERT INTO program_days (user_id, weekday, workout_id, is_rest) VALUES (?, ?, ?, ?)');
        foreach ($days as $day) {
            $weekday   = (int)($day['weekday'] ?? 0);
            $workoutId = isset($day['workout_id']) ? (int)$day['workout_id'] : null;
            $isRest    = !empty($day['is_rest']) ? 1 : 0;
            if ($weekday < 1 || $weekday > 7) {
                continue;
            }
            $stmt->execute([$userId, $weekday, $workoutId, $isRest]);
        }

        $pdo->commit();
    } catch (Throwable $e) {
        $pdo->rollBack();
        json_error('Failed to assign program', 500);
    }

    json_response(['status' => 'ok']);
}

if ($path === '/api/program/week' && $method === 'GET') {
    $user = get_auth_user($pdo);

    // On essaie dabord de charger un programme personnalise depuis la base
    $stmt = $pdo->prepare('SELECT * FROM program_days WHERE user_id = ? ORDER BY weekday');
    $stmt->execute([$user['id']]);
    $days = $stmt->fetchAll();

    if (!$days) {
        // Fallback : programme statique similaire à ton AppState actuel
        $program = [
            ['weekday' => 1, 'day_label' => 'Lundi',    'is_rest' => false, 'title' => 'Full Body', 'duration_minutes' => 30, 'intensity' => 'Moderee', 'estimated_calories' => 230, 'exercises' => []],
            ['weekday' => 2, 'day_label' => 'Mardi',    'is_rest' => false, 'title' => 'Haut du corps', 'duration_minutes' => 25, 'intensity' => 'Moderee', 'estimated_calories' => 210, 'exercises' => []],
            ['weekday' => 3, 'day_label' => 'Mercredi', 'is_rest' => false, 'title' => 'Core & gainage', 'duration_minutes' => 20, 'intensity' => 'Moderee', 'estimated_calories' => 180, 'exercises' => []],
            ['weekday' => 4, 'day_label' => 'Jeudi',    'is_rest' => false, 'title' => 'Bas du corps', 'duration_minutes' => 25, 'intensity' => 'Moderee', 'estimated_calories' => 210, 'exercises' => []],
            ['weekday' => 5, 'day_label' => 'Vendredi', 'is_rest' => false, 'title' => 'HIIT brule-graisse', 'duration_minutes' => 18, 'intensity' => 'Elevee', 'estimated_calories' => 260, 'exercises' => []],
            ['weekday' => 6, 'day_label' => 'Samedi',   'is_rest' => false, 'title' => 'Recuperation active', 'duration_minutes' => 15, 'intensity' => 'Legere', 'estimated_calories' => 120, 'exercises' => []],
            ['weekday' => 7, 'day_label' => 'Dimanche', 'is_rest' => true,  'title' => null, 'duration_minutes' => null, 'intensity' => null, 'estimated_calories' => null, 'exercises' => []],
        ];
        json_response($program);
    }

    $program = [];

    foreach ($days as $day) {
        $weekday = (int)$day['weekday'];
        $isRest  = (bool)$day['is_rest'];

        if ($isRest || !$day['workout_id']) {
            $program[] = [
                'weekday'            => $weekday,
                'day_label'          => weekday_label($weekday),
                'is_rest'            => true,
                'title'              => null,
                'duration_minutes'   => null,
                'intensity'          => null,
                'estimated_calories' => null,
                'exercises'          => [],
            ];
            continue;
        }

        $stmtW = $pdo->prepare('SELECT * FROM workouts WHERE id = ? LIMIT 1');
        $stmtW->execute([$day['workout_id']]);
        $workout = $stmtW->fetch();

        if (!$workout) {
            $program[] = [
                'weekday'            => $weekday,
                'day_label'          => weekday_label($weekday),
                'is_rest'            => true,
                'title'              => null,
                'duration_minutes'   => null,
                'intensity'          => null,
                'estimated_calories' => null,
                'exercises'          => [],
            ];
            continue;
        }

        $stmtE = $pdo->prepare(
            'SELECT e.name, COALESCE(we.sets, e.default_sets) AS sets, e.focus
             FROM workout_exercises we
             JOIN exercises e ON e.id = we.exercise_id
             WHERE we.workout_id = ?
             ORDER BY we.position'
        );
        $stmtE->execute([$day['workout_id']]);
        $rows = $stmtE->fetchAll();

        $exercises = [];
        foreach ($rows as $row) {
            $exercises[] = [
                'name'       => $row['name'],
                'sets'       => $row['sets'] ?? '',
                'focus'      => $row['focus'] ?? '',
                'video_url'  => $row['video_url'] ?? null,
            ];
        }

        $program[] = [
            'weekday'            => $weekday,
            'day_label'          => weekday_label($weekday),
            'is_rest'            => false,
            'title'              => $workout['title'],
            'duration_minutes'   => $workout['default_duration'] !== null ? (int)$workout['default_duration'] : null,
            'intensity'          => $workout['intensity'],
            'estimated_calories' => $workout['estimated_calories'] !== null ? (int)$workout['estimated_calories'] : null,
            'exercises'          => $exercises,
        ];
    }

    json_response($program);
}

// Route non trouvée
json_error('Not found', 404);
