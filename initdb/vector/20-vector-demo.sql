-- MariaDB Vector demo (11.8 profile). vDB MariaDB offers 11.8 LTS, 11.4 LTS and 10.11 LTS;
-- MariaDB Vector needs 11.8.
CREATE DATABASE IF NOT EXISTS vector_demo CHARACTER SET utf8mb4 COLLATE utf8mb4_uca1400_ai_ci;
CREATE TABLE IF NOT EXISTS vector_demo.docs (
  id INT AUTO_INCREMENT PRIMARY KEY,
  title VARCHAR(200) NOT NULL,
  embedding VECTOR(3) NOT NULL,
  VECTOR INDEX (embedding) DISTANCE=cosine
);
INSERT INTO vector_demo.docs (title, embedding) VALUES
  ('Hà Nội', VEC_FromText('[1, 0, 0]')),
  ('Hồ Chí Minh', VEC_FromText('[0, 1, 0]')),
  ('Hải Phòng', VEC_FromText('[0.9, 0.1, 0]'));
