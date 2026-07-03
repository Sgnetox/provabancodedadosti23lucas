# Lab MySQL — MediCore · Lucas Vasconcelos (20051992)

Site de evidências da atividade de Banco de Dados (MySQL) — cenário clínico MediCore.

## Conteúdo
- `index.html` — página de evidências (schema, procedure, índice + EXPLAIN, reflexão)
- `assets/` — screenshots do MySQL (schema, CALL, EXPLAIN antes/depois)
- `lab-completo.sql` — script SQL completo, testado em MySQL 8.4

## Objetos SQL entregues
- **Grupo A:** procedure `sp_relatorio_consultas_2025` (cursor + `SIGNAL SQLSTATE '45000'`)
- **Grupo B:** índice composto `idx_consultas_paciente_data (paciente_id, data_consulta)` + análise `EXPLAIN`

## Ambiente
MySQL 8.4 local · schema `lab_20051992`.

Publicado na Vercel.
