-- =====================================================================
-- ATIVIDADE: Laboratorio MySQL + Site de Evidencias (MediCore)
-- Aluno : Lucas Vasconcelos - TI23  | Matricula: 20051992
-- Schema: lab_20051992
-- SGBD  : MySQL 8.4
-- =====================================================================
-- Objetos entregues (2, um de cada grupo exigido):
--   GRUPO A -> Procedure com CURSOR + SIGNAL (sp_relatorio_consultas_2025)
--   GRUPO B -> Indice COMPOSTO (paciente_id, data_consulta) + EXPLAIN
--
-- NOTA didatica sobre a ORDEM: a FK consultas.paciente_id cria um indice
-- automatico em paciente_id. Para o EXPLAIN "antes" mostrar varredura
-- total (key=NULL) e o "depois" mostrar o indice composto, criamos o
-- indice ANTES e adicionamos a FK DEPOIS (via ALTER) - a FK reaproveita
-- o indice composto. Pratica normal: indexar e depois criar a FK.
-- =====================================================================


-- #####################################################################
-- # PARTE 1 - SCHEMA (recria do zero pra um EXPLAIN "antes" limpo)    #
-- #####################################################################

DROP SCHEMA IF EXISTS lab_20051992;
CREATE SCHEMA lab_20051992;
USE lab_20051992;


-- #####################################################################
-- # PARTE 2 - TABELAS                                                 #
-- #  (consultas SEM a FK inline; a FK entra na PARTE 6, apos o indice) #
-- #####################################################################

CREATE TABLE pacientes (
    id        INT AUTO_INCREMENT PRIMARY KEY,
    nome      VARCHAR(100) NOT NULL,
    cpf       VARCHAR(14)  NOT NULL,
    data_nasc DATE         NOT NULL
);

CREATE TABLE consultas (
    id            INT AUTO_INCREMENT PRIMARY KEY,
    paciente_id   INT          NOT NULL,
    data_consulta DATE         NOT NULL,
    especialidade VARCHAR(80)  NOT NULL
);

CREATE TABLE prontuarios (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    consulta_id INT          NOT NULL,
    observacao  VARCHAR(500) NOT NULL,
    CONSTRAINT fk_prontuario_consulta
        FOREIGN KEY (consulta_id) REFERENCES consultas(id)
);

CREATE TABLE auditoria (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    tabela      VARCHAR(50)  NOT NULL,
    operacao    VARCHAR(20)  NOT NULL,
    registro_id INT          NOT NULL,
    usuario     VARCHAR(100) NULL,
    criado_em   DATETIME     NOT NULL
);


-- #####################################################################
-- # PARTE 3 - DADOS (6 pacientes, 12 consultas - acima do minimo)     #
-- #####################################################################

INSERT INTO pacientes (nome, cpf, data_nasc) VALUES
('Ana Ribeiro',   '111.111.111-11', '1990-05-20'),
('Bruno Castro',  '222.222.222-22', '1985-11-03'),
('Carla Nunes',   '333.333.333-33', '2001-02-14'),
('Diego Alves',   '444.444.444-44', '1968-07-30'),
('Elaine Prado',  '555.555.555-55', '1995-09-09'),
('Fabio Moraes',  '666.666.666-66', '1978-12-25');

INSERT INTO consultas (paciente_id, data_consulta, especialidade) VALUES
(1, '2025-01-15', 'Clinica Geral'),
(1, '2025-03-20', 'Cardiologia'),
(1, '2024-11-10', 'Dermatologia'),
(2, '2025-02-05', 'Cardiologia'),
(2, '2025-06-30', 'Ortopedia'),
(3, '2024-12-01', 'Clinica Geral'),
(3, '2025-05-12', 'Neurologia'),
(4, '2025-04-18', 'Neurologia'),
(4, '2025-08-22', 'Cardiologia'),
(5, '2025-07-07', 'Dermatologia'),
(5, '2024-10-19', 'Clinica Geral'),
(6, '2025-09-01', 'Ortopedia');

INSERT INTO prontuarios (consulta_id, observacao) VALUES
(1, 'Paciente com quadro estavel. Retorno em 6 meses.'),
(2, 'Pressao alterada. Solicitado exame de sangue.'),
(4, 'Historico familiar de cardiopatia. Acompanhar.'),
(8, 'Encaminhado para ressonancia.');


-- #####################################################################
-- # PARTE 4 - GRUPO B: EXPLAIN ANTES (varredura total, key=NULL)      #
-- #  >>> PRINT 1 <<<                                                   #
-- #####################################################################

EXPLAIN SELECT id, especialidade
FROM consultas
WHERE paciente_id = 1 AND data_consulta >= '2025-01-01';


-- #####################################################################
-- # PARTE 5 - GRUPO B: cria indice composto e EXPLAIN DEPOIS          #
-- #  >>> PRINT 2 <<<                                                   #
-- #####################################################################

CREATE INDEX idx_consultas_paciente_data
ON consultas (paciente_id, data_consulta);

EXPLAIN SELECT id, especialidade
FROM consultas
WHERE paciente_id = 1 AND data_consulta >= '2025-01-01';


-- #####################################################################
-- # PARTE 6 - Adiciona a FK exigida (reaproveita o indice composto)   #
-- #####################################################################

ALTER TABLE consultas
    ADD CONSTRAINT fk_consulta_paciente
    FOREIGN KEY (paciente_id) REFERENCES pacientes(id);


-- #####################################################################
-- # PARTE 7 - GRUPO A: PROCEDURE com CURSOR + SIGNAL                  #
-- #####################################################################

DROP PROCEDURE IF EXISTS sp_relatorio_consultas_2025;

DELIMITER $$

CREATE PROCEDURE sp_relatorio_consultas_2025(IN p_paciente_id INT)
BEGIN
    DECLARE done INT DEFAULT FALSE;
    DECLARE v_id    INT;
    DECLARE v_nome  VARCHAR(100);
    DECLARE v_qtd   INT;
    DECLARE v_existe INT;

    -- Cursor sobre pacientes (todos, ou so o informado)
    DECLARE cur_pac CURSOR FOR
        SELECT id, nome FROM pacientes
        WHERE p_paciente_id IS NULL OR id = p_paciente_id
        ORDER BY id;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;

    -- VALIDACAO com SIGNAL: se informou um paciente, ele precisa existir
    IF p_paciente_id IS NOT NULL THEN
        SELECT COUNT(*) INTO v_existe FROM pacientes WHERE id = p_paciente_id;
        IF v_existe = 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Paciente inexistente!';
        END IF;
    END IF;

    -- Tabela temporaria de saida
    DROP TEMPORARY TABLE IF EXISTS tmp_rel;
    CREATE TEMPORARY TABLE tmp_rel (
        paciente_id INT,
        nome VARCHAR(100),
        total_consultas_2025 INT
    );

    OPEN cur_pac;
    lp: LOOP
        FETCH cur_pac INTO v_id, v_nome;
        IF done THEN LEAVE lp; END IF;

        -- Conta consultas de 2025 desse paciente (subconsulta)
        SELECT COUNT(*) INTO v_qtd
        FROM consultas
        WHERE paciente_id = v_id AND YEAR(data_consulta) = 2025;

        INSERT INTO tmp_rel VALUES (v_id, v_nome, v_qtd);
    END LOOP lp;
    CLOSE cur_pac;

    SELECT * FROM tmp_rel ORDER BY paciente_id;
END$$

DELIMITER ;


-- #####################################################################
-- # PARTE 8 - TESTES DA PROCEDURE                                     #
-- #####################################################################

-- Todos os pacientes:
CALL sp_relatorio_consultas_2025(NULL);

-- So o paciente 1 (Ana):
CALL sp_relatorio_consultas_2025(1);

-- Paciente inexistente -> dispara SIGNAL (erro proposital):
-- CALL sp_relatorio_consultas_2025(999);
