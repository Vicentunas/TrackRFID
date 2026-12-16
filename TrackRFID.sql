-- 1. Criar e selecionar a base de dados
CREATE DATABASE IF NOT EXISTS smartstock_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE smartstock_db;

-- 2. Tabela de Utilizadores (Administradores, Operadores e Colaboradores)
CREATE TABLE Users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    employee_number VARCHAR(20) UNIQUE NOT NULL,
    email VARCHAR(100) UNIQUE,
    role ENUM('Admin', 'Operador', 'Colaborador') NOT NULL DEFAULT 'Colaborador',
    password_hash VARCHAR(255) NULL, -- Colaboradores não precisam de password (usam RFID)
    active BOOLEAN NOT NULL DEFAULT TRUE
);

-- 3. Tabela de Cartões RFID
CREATE TABLE RFIDCards (
    id INT AUTO_INCREMENT PRIMARY KEY,
    uid VARCHAR(50) UNIQUE NOT NULL,
    user_id INT NOT NULL,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    assigned_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES Users(id) ON DELETE CASCADE
);

-- 4. Tabela de Categorias de Equipamento
CREATE TABLE Categories (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(50) UNIQUE NOT NULL,
    description TEXT
);

-- 5. Tabela de Equipamentos
CREATE TABLE Equipment (
    id INT AUTO_INCREMENT PRIMARY KEY,
    code VARCHAR(30) UNIQUE NOT NULL,
    name VARCHAR(100) NOT NULL,
    category_id INT NOT NULL,
    status ENUM('Disponível', 'Emprestado', 'Em manutenção', 'Indisponível') NOT NULL DEFAULT 'Disponível',
    location VARCHAR(100),
    description TEXT,
    FOREIGN KEY (category_id) REFERENCES Categories(id)
);

-- 6. Tabela de Empréstimos
CREATE TABLE Loans (
    id INT AUTO_INCREMENT PRIMARY KEY,
    equipment_id INT NOT NULL,
    user_id INT NOT NULL,       -- Colaborador que levantou
    operator_id INT NULL,       -- Operador que registou (pode ser NULL se o colaborador fizer sozinho no terminal)
    loan_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    expected_return DATETIME NOT NULL,
    status ENUM('Ativo', 'Devolvido', 'Atrasado') NOT NULL DEFAULT 'Ativo',
    FOREIGN KEY (equipment_id) REFERENCES Equipment(id),
    FOREIGN KEY (user_id) REFERENCES Users(id),
    FOREIGN KEY (operator_id) REFERENCES Users(id)
);

-- 7. Tabela de Devoluções
CREATE TABLE Returns (
    id INT AUTO_INCREMENT PRIMARY KEY,
    loan_id INT UNIQUE NOT NULL,
    operator_id INT NOT NULL,   -- Operador que validou o estado do equipamento
    return_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    equipment_condition ENUM('Bom estado', 'Danificado', 'Necessita manutenção') NOT NULL DEFAULT 'Bom estado',
    observations TEXT,
    FOREIGN KEY (loan_id) REFERENCES Loans(id),
    FOREIGN KEY (operator_id) REFERENCES Users(id)
);

-- ==========================================
-- DADOS DE TESTE INICIAIS
-- ==========================================

INSERT INTO Users (name, employee_number, email, role, password_hash) VALUES
('Admin Principal', 'EMP001', 'admin@smartstock.pt', 'Admin', 'admin123'),
('Carlos Operador', 'EMP002', 'carlos@smartstock.pt', 'Operador', 'op123'),
('João Silva', 'EMP003', 'joao.silva@smartstock.pt', 'Colaborador', NULL),
('Maria Santos', 'EMP004', 'maria.santos@smartstock.pt', 'Colaborador', NULL);

INSERT INTO RFIDCards (uid, user_id) VALUES
('A1B2C3D4', 3), -- Cartão do João Silva
('E5F6G7H8', 4); -- Cartão da Maria Santos

INSERT INTO Categories (name, description) VALUES
('Câmaras', 'Câmaras de vídeo, cinema e fotografia'),
('Áudio', 'Microfones, gravadores e mesas de mistura'),
('Iluminação', 'Focos LED, softboxes e refletores'),
('Acessórios', 'Tripés, baterias, cartões de memória e cabos');

INSERT INTO Equipment (code, name, category_id, status, location, description) VALUES
('CAM-001', 'Sony FX3 Cinema Line', 1, 'Disponível', 'Armário A1', 'Câmara Full-Frame 4K'),
('CAM-002', 'Canon EOS R6 Mark II', 1, 'Disponível', 'Armário A1', 'Corpo mirrorless + lente 24-70mm'),
('AUD-001', 'Kit Microfone Sem Fios Rode', 2, 'Disponível', 'Gaveta B2', '2 transmissores + 1 recetor'),
('ILU-001', 'Foco LED Aputure 120d II', 3, 'Em manutenção', 'Bancada Técnica', 'A aguardar cabo de alimentação'),
('ACE-001', 'Tripé Manfrotto Carbono', 4, 'Disponível', 'Suporte Parede', 'Cabeça fluida para vídeo');