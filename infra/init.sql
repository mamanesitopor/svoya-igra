-- Включаем расширение для генерации UUID (встроено в PostgreSQL 13+)
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- 1. Таблица пользователей
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    games_played INT DEFAULT 0 CHECK (games_played >= 0),
    wins INT DEFAULT 0 CHECK (wins >= 0),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 2. Типы и таблица комнат
CREATE TYPE room_status AS ENUM ('waiting', 'playing', 'finished');

CREATE TABLE rooms (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(6) UNIQUE NOT NULL,
    host_id UUID REFERENCES users(id) ON DELETE CASCADE,
    status room_status DEFAULT 'waiting',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    finished_at TIMESTAMP WITH TIME ZONE
);

-- 3. Участники комнаты
CREATE TABLE room_players (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    room_id UUID REFERENCES rooms(id) ON DELETE CASCADE,
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    score INT DEFAULT 0,
    is_host BOOLEAN DEFAULT FALSE,
    joined_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(room_id, user_id)
);

-- 4. Категории вопросов
CREATE TABLE categories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) NOT NULL
);

-- 5. Банк вопросов
CREATE TABLE questions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    category_id UUID REFERENCES categories(id) ON DELETE CASCADE,
    cost INT NOT NULL CHECK (cost IN (100, 200, 300)),
    text TEXT NOT NULL,
    correct_answer TEXT NOT NULL
);

-- 6. Вопросы конкретной игры (табло 3x3)
CREATE TABLE room_questions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    room_id UUID REFERENCES rooms(id) ON DELETE CASCADE,
    question_id UUID REFERENCES questions(id) ON DELETE CASCADE,
    is_answered BOOLEAN DEFAULT FALSE
);

-- 7. История ответов
CREATE TABLE answers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    room_id UUID REFERENCES rooms(id) ON DELETE CASCADE,
    question_id UUID REFERENCES questions(id) ON DELETE CASCADE,
    player_id UUID REFERENCES users(id) ON DELETE CASCADE,
    is_correct BOOLEAN NOT NULL,
    points_delta INT NOT NULL,
    answered_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Индексы для ускорения
CREATE INDEX idx_rooms_code ON rooms(code);
CREATE INDEX idx_room_players_room ON room_players(room_id);
CREATE INDEX idx_room_questions_room ON room_questions(room_id);

-- === ТЕСТОВЫЕ ДАННЫЕ (Seed) ===
INSERT INTO categories (name) VALUES ('История'), ('Наука'), ('Кино');

INSERT INTO questions (category_id, cost, text, correct_answer) 
SELECT id, 100, 'В каком году началась Вторая мировая война?', '1939' FROM categories WHERE name = 'История';

INSERT INTO questions (category_id, cost, text, correct_answer) 
SELECT id, 200, 'Самая близкая к Земле звезда (кроме Солнца)?', 'Проксима Центавра' FROM categories WHERE name = 'Наука';

INSERT INTO questions (category_id, cost, text, correct_answer) 
SELECT id, 300, 'Какой фильм получил Оскар за лучший фильм в 1994 году?', 'Форрест Гамп' FROM categories WHERE name = 'Кино';