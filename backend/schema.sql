-- Schéma minimal pour backend FitAI (MySQL)

CREATE TABLE IF NOT EXISTS users (
  id            INT AUTO_INCREMENT PRIMARY KEY,
  email         VARCHAR(255) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  role          VARCHAR(20) NOT NULL DEFAULT 'athlete',
  created_at    DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS user_tokens (
  id         INT AUTO_INCREMENT PRIMARY KEY,
  user_id    INT NOT NULL,
  token      VARCHAR(128) NOT NULL UNIQUE,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS profiles (
  id                         INT AUTO_INCREMENT PRIMARY KEY,
  user_id                    INT NOT NULL,
  first_name                 VARCHAR(100) NOT NULL,
  level                      VARCHAR(50) NOT NULL,
  main_goal                  VARCHAR(100) NOT NULL,
  sessions_per_week          INT NOT NULL,
  session_duration_minutes   INT NOT NULL,
  created_at                 DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at                 DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS profile_equipment (
  id         INT AUTO_INCREMENT PRIMARY KEY,
  profile_id INT NOT NULL,
  name       VARCHAR(100) NOT NULL,
  FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS sessions (
  id               INT AUTO_INCREMENT PRIMARY KEY,
  user_id          INT NOT NULL,
  custom_title     VARCHAR(150) NULL,
  performed_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  duration_minutes INT NOT NULL,
  calories         INT NOT NULL,
  posture_score    INT NULL,
  reps             INT NULL,
  source           VARCHAR(50) NULL,
  created_at       DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS workouts (
  id                 INT AUTO_INCREMENT PRIMARY KEY,
  title              VARCHAR(150) NOT NULL,
  intensity          VARCHAR(50) NULL,
  default_duration   INT NULL,
  estimated_calories INT NULL,
  goal_tag           VARCHAR(50) NULL,
  created_at         DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS exercises (
  id               INT AUTO_INCREMENT PRIMARY KEY,
  name             VARCHAR(150) NOT NULL,
  default_sets     VARCHAR(50) NULL,
  focus            VARCHAR(150) NULL,
  equipment_needed VARCHAR(100) NULL,
  video_url        VARCHAR(255) NULL,
  created_at       DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS workout_exercises (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  workout_id  INT NOT NULL,
  exercise_id INT NOT NULL,
  position    INT NOT NULL,
  sets        VARCHAR(50) NULL,
  FOREIGN KEY (workout_id) REFERENCES workouts(id) ON DELETE CASCADE,
  FOREIGN KEY (exercise_id) REFERENCES exercises(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS program_days (
  id         INT AUTO_INCREMENT PRIMARY KEY,
  user_id    INT NOT NULL,
  weekday    TINYINT NOT NULL, -- 1 = lundi, 7 = dimanche
  workout_id INT NULL,
  is_rest    TINYINT(1) NOT NULL DEFAULT 0,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (workout_id) REFERENCES workouts(id),
  UNIQUE KEY uq_user_weekday (user_id, weekday)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
