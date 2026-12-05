-- Jalankan SEKALI di database aplikasi, setelah import database asli.
CREATE TABLE `h_ujian_detail` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `h_ujian_id` int(11) NOT NULL,
  `nomor_urut` int(11) NOT NULL,
  `id_soal` int(11) NOT NULL,
  `jawaban` char(1) DEFAULT NULL,
  `ragu` enum('Y','N') NOT NULL DEFAULT 'N',
  `updated_at` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_ujian_nomor` (`h_ujian_id`,`nomor_urut`),
  CONSTRAINT `fk_detail_h_ujian` FOREIGN KEY (`h_ujian_id`)
    REFERENCES `h_ujian` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8;
