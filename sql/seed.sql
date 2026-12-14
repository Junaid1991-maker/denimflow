SET search_path TO denimflow;
BEGIN;
TRUNCATE operators, machines, operations, lines, styles, machine_types,
         defect_types, buyers
RESTART IDENTITY CASCADE;

INSERT INTO buyers (buyer_name, country) VALUES
  ('NordWear EU',        'Germany'),
  ('Baltic Blue Retail', 'Poland');

  INSERT INTO styles (style_code, description, fit, fabric_type, wash_type, costing_sam) VALUES
  ('DF-SL01', '5-pocket slim fit, stretch denim',            'slim',    'stretch',      'enzyme + PP spray',           15.00),
  ('DF-RG01', '5-pocket regular fit, rigid denim',           'regular', 'rigid',        'stone + enzyme',              13.00),
  ('DF-SK01', '5-pocket skinny, high-stretch denim',         'skinny',  'high-stretch', 'enzyme + tint',               16.00),
  ('DF-RX01', '5-pocket relaxed fit, rigid, heavy whiskers', 'relaxed', 'rigid',        'stone + whiskers + PP spray', 17.00);

  INSERT INTO machine_types (machine_type, description) VALUES
  ('SNLS',   'Single needle lockstitch'),
  ('DNLS',   'Double needle lockstitch'),
  ('DNCS',   'Double needle chainstitch (flatbed, with folder)'),
  ('OL3',    '3-thread overlock'),
  ('OL5',    '5-thread safety stitch overlock'),
  ('FOA',    'Feed-off-the-arm, 2/3-needle chainstitch'),
  ('WB',     'Waistband machine, multi-needle chainstitch'),
  ('BLM',    'Belt loop making machine'),
  ('BTK',    'Bartack (computerised)'),
  ('BH',     'Keyhole buttonhole'),
  ('PRESS',  'Snap press for shank button and rivets'),
  ('IRON',   'Steam iron / pocket creasing station'),
  ('MANUAL', 'Manual / helper operation (no machine)');

  CREATE TEMP TABLE base_bulletin (op_seq INT, op_name TEXT, machine_type TEXT, sam NUMERIC(5,2)) ON COMMIT DROP;

INSERT INTO base_bulletin VALUES
  -- Small parts
  ( 10, 'Make belt loop strip',                         'BLM',    0.20),
  ( 20, 'Cut belt loops to length',                     'MANUAL', 0.10),
  ( 30, 'Hem back pocket tops (pair)',                  'DNCS',   0.22),
  ( 40, 'Back pocket design stitch (pair)',             'DNLS',   0.45),
  ( 50, 'Crease back pockets (pair)',                   'IRON',   0.30),
  ( 60, 'Hem coin pocket top',                          'DNCS',   0.12),
  ( 70, 'Crease coin pocket',                           'IRON',   0.15),
  ( 80, 'Overlock fly and fly shield',                  'OL3',    0.28),
  -- Front
  ( 90, 'Attach coin pocket to right facing',           'DNLS',   0.35),
  (100, 'Attach facings to pocket bags (pair)',         'SNLS',   0.45),
  (110, 'Attach pocket bags to fronts at mouth (pair)', 'SNLS',   0.40),
  (120, 'Topstitch front pocket mouths (pair)',         'DNLS',   0.40),
  (130, 'Close pocket bags (pair)',                     'OL5',    0.40),
  (140, 'Stay-stitch pocket bags at side and waist',    'SNLS',   0.40),
  (150, 'Attach zip to fly shield',                     'SNLS',   0.30),
  (160, 'Attach fly and zip to left front',             'SNLS',   0.35),
  (170, 'J-stitch fly topstitch',                       'DNLS',   0.40),
  (180, 'Join front rise and attach fly shield',        'SNLS',   0.40),
  -- Back
  (190, 'Attach yokes to back panels (pair)',           'FOA',    0.45),
  (200, 'Join back rise (seat seam)',                   'FOA',    0.35),
  (210, 'Mark back pocket positions',                   'MANUAL', 0.25),
  (220, 'Attach back pockets (pair)',                   'DNLS',   0.90),
  -- Assembly
  (230, 'Join side seams with care label (pair)',       'OL5',    0.65),
  (240, 'Topstitch side seams below pocket (pair)',     'SNLS',   0.45),
  (250, 'Join inseam, felled (pair)',                   'FOA',    0.70),
  (260, 'Attach main and size label to back panel',     'SNLS',   0.30),
  (270, 'Attach waistband',                             'WB',     0.75),
  (280, 'Close waistband ends (pair)',                  'SNLS',   0.55),
  (290, 'Hem leg bottoms (pair)',                       'SNLS',   0.60),
  (300, 'Attach belt loops (bartack, 5-7 loops)',       'BTK',    0.60),
  (310, 'Bartack pocket corners and fly',               'BTK',    0.55),
  (320, 'Keyhole buttonhole on waistband',              'BH',     0.20),
  (330, 'Attach back patch (leather/jacron)',           'SNLS',   0.40),
  -- Trims (many plants do these after wash)
  (340, 'Attach shank button',                          'PRESS',  0.15),
  (350, 'Attach rivets (6 pcs)',                        'PRESS',  0.35);

  INSERT INTO operations (style_code, op_seq, op_name, machine_type, sam)
SELECT s.style_code, b.op_seq, b.op_name, b.machine_type,
       ROUND(b.sam * f.factor, 2)
FROM base_bulletin b
CROSS JOIN (VALUES ('DF-RG01', 1.00),
                   ('DF-SL01', 1.08),
                   ('DF-SK01', 1.15),
                   ('DF-RX01', 1.05)) AS f(style_code, factor)
JOIN styles s ON s.style_code = f.style_code;

INSERT INTO lines (line_id, line_name, planned_operators)
SELECT n, 'Line ' || LPAD(n::TEXT, 2, '0'), (ARRAY[34,36,32,38,35,30,40,33,36,34])[n]
FROM generate_series(1, 10) AS n;

CREATE TEMP TABLE line_machine_set (machine_type TEXT, qty INT, spares INT) ON COMMIT DROP;
INSERT INTO line_machine_set VALUES
  ('SNLS',10,4), ('DNLS',5,2), ('DNCS',2,1), ('OL3',1,1), ('OL5',3,1),
  ('FOA', 3,1),  ('WB',  1,1), ('BLM', 1,0), ('BTK',2,1), ('BH', 1,0),
  ('PRESS',1,0), ('IRON',2,0);

INSERT INTO machines (machine_id, machine_type, line_id, status)
SELECT l.line_id * 100 + ROW_NUMBER() OVER (PARTITION BY l.line_id ORDER BY m.machine_type, g.k),
       m.machine_type, l.line_id, 'active'
FROM lines l
CROSS JOIN line_machine_set m
CROSS JOIN LATERAL generate_series(1, m.qty) AS g(k);

INSERT INTO machines (machine_id, machine_type, line_id, status)
SELECT 9000 + ROW_NUMBER() OVER (ORDER BY m.machine_type, g.k),
       m.machine_type, NULL, 'spare'
FROM line_machine_set m
CROSS JOIN LATERAL generate_series(1, m.spares) AS g(k);

INSERT INTO operators (operator_id, line_id, skill_grade, join_date)
SELECT l.line_id * 1000 + n,
       l.line_id,
       CASE WHEN n % 4 = 1 THEN 'A' WHEN n % 4 = 0 THEN 'C' ELSE 'B' END,
       DATE '2019-01-01' + ((l.line_id * 1000 + n) * 37) % 2700
FROM lines l
CROSS JOIN LATERAL generate_series(1, l.planned_operators + 2) AS n;

INSERT INTO defect_types (defect_code, defect_name, category) VALUES
  ('S01', 'Broken stitch',                  'sewing'),
  ('S02', 'Skip stitch',                    'sewing'),
  ('S03', 'Open seam',                      'sewing'),
  ('S04', 'Uneven / wavy topstitch',        'sewing'),
  ('S05', 'Puckering',                      'sewing'),
  ('S06', 'Raw edge out',                   'sewing'),
  ('S07', 'Wrong SPI',                      'sewing'),
  ('S08', 'Pocket placement off / uneven',  'sewing'),
  ('S09', 'Bartack missing or misplaced',   'sewing'),
  ('S10', 'Waistband twist / uneven',       'sewing'),
  ('S11', 'Uncut / loose threads',          'sewing'),
  ('W01', 'Shade variation within lot',     'wash'),
  ('W02', 'Over-abrasion',                  'wash'),
  ('W03', 'Under-abrasion',                 'wash'),
  ('W04', 'Whisker placement / intensity',  'wash'),
  ('W05', 'Spots or stains after wash',     'wash'),
  ('W06', 'Wash damage / holes',            'wash'),
  ('W07', 'Uneven PP spray / tint',         'wash'),
  ('F01', 'Shade band mix in panels',       'fabric'),
  ('F02', 'Slub / yarn fault',              'fabric'),
  ('F03', 'Hole / weaving fault',           'fabric'),
  ('F04', 'Shrinkage out of tolerance',     'fabric'),
  ('F05', 'Oil stain on fabric',            'fabric'),
  ('F06', 'Skew / bowing',                  'fabric');

DO $$
DECLARE seq TEXT;
BEGIN
  seq := pg_get_serial_sequence('denimflow.machines', 'machine_id');
  IF seq IS NOT NULL THEN
    PERFORM setval(seq, (SELECT MAX(machine_id::INT) FROM denimflow.machines));
  END IF;
  seq := pg_get_serial_sequence('denimflow.operators', 'operator_id');
  IF seq IS NOT NULL THEN
    PERFORM setval(seq, (SELECT MAX(operator_id::INT) FROM denimflow.operators));
  END IF;
END $$;

COMMIT;