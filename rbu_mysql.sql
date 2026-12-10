-- =====================================================================
--  RBU  -  UNIVERSITY MANAGEMENT SYSTEM  -  DATABASE PROJECT
--  Database : MySQL 8.0 or newer
--  Contents : 15 tables, keys and rules (constraints), sample data, indexes,
--             4 functions, 5 triggers, 6 views, 3 stored procedures
--  How to run: open this file in MySQL Workbench (or the mysql command line) and run the whole script.
--             It deletes and re-creates everything, so you can run it again any time.
--  Sample data covers 3 semesters (July 2025 to December 2026);
--  "today" in the data is 2 December 2026, in the middle of the Odd Semester 2026-27.
--  All people, phone numbers and e-mail addresses are made up.
-- =====================================================================

DROP DATABASE IF EXISTS rbu_db;
CREATE DATABASE rbu_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE rbu_db;

-- ---------------------------------------------------------------------
-- 1. SCHOOL : the big academic units of the university, each led by a dean
-- ---------------------------------------------------------------------
CREATE TABLE school (
    school_id         INT AUTO_INCREMENT PRIMARY KEY,
    school_name       VARCHAR(80)  NOT NULL UNIQUE,
    building          VARCHAR(30)  NOT NULL,
    established_year  INT          NOT NULL CHECK (established_year BETWEEN 1900 AND 2100),
    dean_faculty_id   INT          -- linked to faculty table further below
);

-- ---------------------------------------------------------------------
-- 2. DEPARTMENT : departments inside a school, each led by a head (HOD)
-- ---------------------------------------------------------------------
CREATE TABLE department (
    dept_id         INT AUTO_INCREMENT PRIMARY KEY,
    dept_name       VARCHAR(80)  NOT NULL UNIQUE,
    dept_code       VARCHAR(10)  NOT NULL UNIQUE,
    school_id       INT          NOT NULL,
    hod_faculty_id  INT,         -- linked to faculty table further below
    CONSTRAINT fk_dept_school FOREIGN KEY (school_id) REFERENCES school(school_id)
);

-- ---------------------------------------------------------------------
-- 3. PROGRAM : degree courses students join (B.Tech, BCA, MBA, ...)
-- ---------------------------------------------------------------------
CREATE TABLE program (
    program_id      INT AUTO_INCREMENT PRIMARY KEY,
    program_name    VARCHAR(80)   NOT NULL UNIQUE,
    program_code    VARCHAR(10)   NOT NULL UNIQUE,
    dept_id         INT           NOT NULL,
    degree_level    VARCHAR(3)    NOT NULL CHECK (degree_level IN ('UG', 'PG', 'PhD')),
    duration_years  INT           NOT NULL CHECK (duration_years BETWEEN 1 AND 6),
    total_seats     INT           NOT NULL CHECK (total_seats > 0),
    annual_fee      DECIMAL(10,2) NOT NULL CHECK (annual_fee >= 0),
    CONSTRAINT fk_program_dept FOREIGN KEY (dept_id) REFERENCES department(dept_id)
);

-- ---------------------------------------------------------------------
-- 4. FACULTY : teachers of the university
-- ---------------------------------------------------------------------
CREATE TABLE faculty (
    faculty_id      INT AUTO_INCREMENT PRIMARY KEY,
    emp_code        VARCHAR(10)   NOT NULL UNIQUE,
    first_name      VARCHAR(50)   NOT NULL,
    last_name       VARCHAR(50)   NOT NULL,
    gender          CHAR(1)       NOT NULL CHECK (gender IN ('M', 'F', 'O')),
    date_of_birth   DATE          NOT NULL,
    email           VARCHAR(100)  NOT NULL UNIQUE,
    phone           VARCHAR(15)   NOT NULL UNIQUE,
    dept_id         INT           NOT NULL,
    designation     VARCHAR(25)   NOT NULL
                    CHECK (designation IN ('Professor', 'Associate Professor', 'Assistant Professor')),
    qualification   VARCHAR(60)   NOT NULL,
    joining_date    DATE          NOT NULL,
    monthly_salary  DECIMAL(10,2) NOT NULL CHECK (monthly_salary > 0),
    status          VARCHAR(10)   NOT NULL DEFAULT 'Active'
                    CHECK (status IN ('Active', 'On Leave', 'Retired', 'Resigned')),
    CONSTRAINT fk_faculty_dept FOREIGN KEY (dept_id) REFERENCES department(dept_id)
);

-- Deans and heads of department are faculty members (added now that faculty exists)
ALTER TABLE school
    ADD CONSTRAINT fk_school_dean FOREIGN KEY (dean_faculty_id) REFERENCES faculty(faculty_id);
ALTER TABLE department
    ADD CONSTRAINT fk_dept_hod FOREIGN KEY (hod_faculty_id) REFERENCES faculty(faculty_id);

-- ---------------------------------------------------------------------
-- 5. STUDENT : everyone admitted to RBU
-- ---------------------------------------------------------------------
CREATE TABLE student (
    student_id        INT AUTO_INCREMENT PRIMARY KEY,
    enrollment_no     VARCHAR(15)  NOT NULL UNIQUE,
    first_name        VARCHAR(50)  NOT NULL,
    last_name         VARCHAR(50)  NOT NULL,
    gender            CHAR(1)      NOT NULL CHECK (gender IN ('M', 'F', 'O')),
    date_of_birth     DATE         NOT NULL,
    email             VARCHAR(100) NOT NULL UNIQUE,
    phone             VARCHAR(15)  NOT NULL UNIQUE,
    program_id        INT          NOT NULL,
    admission_year    INT          NOT NULL,
    current_semester  INT          NOT NULL CHECK (current_semester BETWEEN 1 AND 12),
    city              VARCHAR(50)  NOT NULL,
    guardian_name     VARCHAR(100) NOT NULL,
    guardian_phone    VARCHAR(15)  NOT NULL,
    admission_date    DATE         NOT NULL,
    status            VARCHAR(10)  NOT NULL DEFAULT 'Active'
                      CHECK (status IN ('Active', 'Graduated', 'Dropped', 'Suspended')),
    CONSTRAINT fk_student_program FOREIGN KEY (program_id) REFERENCES program(program_id)
);

-- ---------------------------------------------------------------------
-- 6. COURSE : subjects taught at the university (one row per subject)
-- ---------------------------------------------------------------------
CREATE TABLE course (
    course_id    INT AUTO_INCREMENT PRIMARY KEY,
    course_code  VARCHAR(10)  NOT NULL UNIQUE,
    course_name  VARCHAR(80)  NOT NULL,
    dept_id      INT          NOT NULL,     -- department that teaches it
    credits      INT          NOT NULL CHECK (credits BETWEEN 1 AND 6),
    course_type  VARCHAR(10)  NOT NULL CHECK (course_type IN ('Theory', 'Lab', 'Project')),
    CONSTRAINT fk_course_dept FOREIGN KEY (dept_id) REFERENCES department(dept_id)
);

-- ---------------------------------------------------------------------
-- 7. PROGRAM_COURSE : the syllabus - which course is studied in which semester
--    of which programme. One course can be in many programmes (many-to-many).
-- ---------------------------------------------------------------------
CREATE TABLE program_course (
    program_id   INT NOT NULL,
    course_id    INT NOT NULL,
    semester_no  INT NOT NULL CHECK (semester_no BETWEEN 1 AND 12),
    PRIMARY KEY (program_id, course_id),
    CONSTRAINT fk_pc_program FOREIGN KEY (program_id) REFERENCES program(program_id),
    CONSTRAINT fk_pc_course  FOREIGN KEY (course_id)  REFERENCES course(course_id)
);

-- ---------------------------------------------------------------------
-- 8. ACADEMIC_TERM : a semester with its start and end dates
-- ---------------------------------------------------------------------
CREATE TABLE academic_term (
    term_id     INT AUTO_INCREMENT PRIMARY KEY,
    term_name   VARCHAR(30) NOT NULL UNIQUE,
    start_date  DATE        NOT NULL,
    end_date    DATE        NOT NULL,
    CONSTRAINT chk_term_dates CHECK (end_date > start_date)
);

-- ---------------------------------------------------------------------
-- 9. CLASSROOM : lecture halls, labs and seminar rooms
-- ---------------------------------------------------------------------
CREATE TABLE classroom (
    room_id      INT AUTO_INCREMENT PRIMARY KEY,
    room_number  VARCHAR(10)  NOT NULL UNIQUE,
    building     VARCHAR(30)  NOT NULL,
    capacity     INT          NOT NULL CHECK (capacity > 0),
    room_type    VARCHAR(15)  NOT NULL CHECK (room_type IN ('Lecture Hall', 'Lab', 'Seminar Room'))
);

-- ---------------------------------------------------------------------
-- 10. COURSE_OFFERING : a course taught in a particular semester,
--     by a particular teacher, in a particular room
-- ---------------------------------------------------------------------
CREATE TABLE course_offering (
    offering_id   INT AUTO_INCREMENT PRIMARY KEY,
    course_id     INT         NOT NULL,
    term_id       INT         NOT NULL,
    faculty_id    INT         NOT NULL,
    section       VARCHAR(2)  NOT NULL DEFAULT 'A',
    room_id       INT         NOT NULL,
    max_students  INT         NOT NULL CHECK (max_students > 0),
    CONSTRAINT uq_offering UNIQUE (course_id, term_id, section),
    CONSTRAINT fk_off_course  FOREIGN KEY (course_id)  REFERENCES course(course_id),
    CONSTRAINT fk_off_term    FOREIGN KEY (term_id)    REFERENCES academic_term(term_id),
    CONSTRAINT fk_off_faculty FOREIGN KEY (faculty_id) REFERENCES faculty(faculty_id),
    CONSTRAINT fk_off_room    FOREIGN KEY (room_id)    REFERENCES classroom(room_id)
);

-- ---------------------------------------------------------------------
-- 11. ENROLLMENT : a student registered in a course offering,
--     with attendance (classes held and attended)
-- ---------------------------------------------------------------------
CREATE TABLE enrollment (
    enrollment_id     INT AUTO_INCREMENT PRIMARY KEY,
    student_id        INT          NOT NULL,
    offering_id       INT          NOT NULL,
    enrolled_on       DATE         NOT NULL,
    status            VARCHAR(10)  NOT NULL DEFAULT 'Enrolled'
                      CHECK (status IN ('Enrolled', 'Completed', 'Dropped')),
    classes_held      INT          NOT NULL DEFAULT 0 CHECK (classes_held >= 0),
    classes_attended  INT          NOT NULL DEFAULT 0 CHECK (classes_attended >= 0),
    CONSTRAINT uq_student_offering UNIQUE (student_id, offering_id),
    CONSTRAINT chk_attended_le_held CHECK (classes_attended <= classes_held),
    CONSTRAINT fk_enr_student  FOREIGN KEY (student_id)  REFERENCES student(student_id),
    CONSTRAINT fk_enr_offering FOREIGN KEY (offering_id) REFERENCES course_offering(offering_id)
);

-- ---------------------------------------------------------------------
-- 12. EXAM_RESULT : marks for one enrollment. Internal out of 40, external out of 60.
--     total_marks is calculated by the database; grade and grade_point by a trigger.
-- ---------------------------------------------------------------------
CREATE TABLE exam_result (
    enrollment_id   INT          PRIMARY KEY,
    internal_marks  INT          NOT NULL CHECK (internal_marks BETWEEN 0 AND 40),
    external_marks  INT          NOT NULL CHECK (external_marks BETWEEN 0 AND 60),
    total_marks     INT          GENERATED ALWAYS AS (internal_marks + external_marks) STORED,
    grade           VARCHAR(2),
    grade_point     INT,
    result_date     DATE         NOT NULL,
    CONSTRAINT fk_result_enrollment FOREIGN KEY (enrollment_id) REFERENCES enrollment(enrollment_id)
);

-- ---------------------------------------------------------------------
-- 13. HOSTEL : university hostels (separate for boys and girls)
-- ---------------------------------------------------------------------
CREATE TABLE hostel (
    hostel_id         INT AUTO_INCREMENT PRIMARY KEY,
    hostel_name       VARCHAR(60)   NOT NULL UNIQUE,
    hostel_type       VARCHAR(5)    NOT NULL CHECK (hostel_type IN ('Boys', 'Girls')),
    capacity          INT           NOT NULL CHECK (capacity > 0),
    fee_per_semester  DECIMAL(10,2) NOT NULL CHECK (fee_per_semester >= 0)
);

-- ---------------------------------------------------------------------
-- 14. HOSTEL_ALLOTMENT : which student stays in which hostel in a semester
-- ---------------------------------------------------------------------
CREATE TABLE hostel_allotment (
    allotment_id  INT AUTO_INCREMENT PRIMARY KEY,
    student_id    INT          NOT NULL,
    hostel_id     INT          NOT NULL,
    term_id       INT          NOT NULL,
    room_no       VARCHAR(10)  NOT NULL,
    allotted_on   DATE         NOT NULL,
    CONSTRAINT uq_one_hostel_per_term UNIQUE (student_id, term_id),
    CONSTRAINT fk_ha_student FOREIGN KEY (student_id) REFERENCES student(student_id),
    CONSTRAINT fk_ha_hostel  FOREIGN KEY (hostel_id)  REFERENCES hostel(hostel_id),
    CONSTRAINT fk_ha_term    FOREIGN KEY (term_id)    REFERENCES academic_term(term_id)
);

-- ---------------------------------------------------------------------
-- 15. FEE_PAYMENT : money paid by a student for a semester
--     (semester fee = half the yearly programme fee, plus hostel fee if any)
-- ---------------------------------------------------------------------
CREATE TABLE fee_payment (
    payment_id       INT AUTO_INCREMENT PRIMARY KEY,
    student_id       INT           NOT NULL,
    term_id          INT           NOT NULL,
    amount           DECIMAL(10,2) NOT NULL CHECK (amount > 0),
    payment_date     DATE          NOT NULL,
    payment_method   VARCHAR(15)   NOT NULL
                     CHECK (payment_method IN ('Cash', 'UPI', 'Card', 'Net Banking', 'Demand Draft')),
    transaction_ref  VARCHAR(30)   UNIQUE,
    CONSTRAINT fk_fee_student FOREIGN KEY (student_id) REFERENCES student(student_id),
    CONSTRAINT fk_fee_term    FOREIGN KEY (term_id)    REFERENCES academic_term(term_id)
);

-- ---------------------------------------------------------------------
-- INDEXES : make common searches faster
-- ---------------------------------------------------------------------
CREATE INDEX idx_student_name     ON student (last_name, first_name);
CREATE INDEX idx_student_program  ON student (program_id, admission_year);
CREATE INDEX idx_offering_term    ON course_offering (term_id);
CREATE INDEX idx_enrollment_off   ON enrollment (offering_id, status);
CREATE INDEX idx_fee_student_term ON fee_payment (student_id, term_id);

-- =====================================================================
-- FUNCTIONS : small reusable calculations
-- =====================================================================
DELIMITER $$

-- F1. Letter grade from total marks (out of 100)
--     O = Outstanding (90+), A+ (80+), A (70+), B+ (60+), B (50+), C (40+), F = Fail
CREATE FUNCTION fn_grade(p_total INT) RETURNS VARCHAR(2)
DETERMINISTIC NO SQL
BEGIN
    RETURN CASE WHEN p_total >= 90 THEN 'O'
                WHEN p_total >= 80 THEN 'A+'
                WHEN p_total >= 70 THEN 'A'
                WHEN p_total >= 60 THEN 'B+'
                WHEN p_total >= 50 THEN 'B'
                WHEN p_total >= 40 THEN 'C'
                ELSE 'F' END;
END$$

-- F2. Grade point (out of 10) from total marks
CREATE FUNCTION fn_grade_point(p_total INT) RETURNS INT
DETERMINISTIC NO SQL
BEGIN
    RETURN CASE WHEN p_total >= 90 THEN 10
                WHEN p_total >= 80 THEN 9
                WHEN p_total >= 70 THEN 8
                WHEN p_total >= 60 THEN 7
                WHEN p_total >= 50 THEN 6
                WHEN p_total >= 40 THEN 5
                ELSE 0 END;
END$$

-- F3. SGPA = semester grade point average for one student in one semester
--     (each grade point is weighted by the course credits)
CREATE FUNCTION fn_sgpa(p_student_id INT, p_term_id INT) RETURNS DECIMAL(4,2)
READS SQL DATA
BEGIN
    DECLARE v_sgpa DECIMAL(4,2);
    SELECT ROUND(1.0 * SUM(r.grade_point * c.credits) / SUM(c.credits), 2)
          FROM exam_result r
          JOIN enrollment e       ON e.enrollment_id = r.enrollment_id
          JOIN course_offering o  ON o.offering_id   = e.offering_id
          JOIN course c           ON c.course_id     = o.course_id
         WHERE e.student_id = p_student_id
       AND o.term_id = p_term_id
      INTO v_sgpa;
    RETURN v_sgpa;
END$$

-- F4. CGPA = cumulative grade point average over all semesters so far
CREATE FUNCTION fn_cgpa(p_student_id INT) RETURNS DECIMAL(4,2)
READS SQL DATA
BEGIN
    DECLARE v_cgpa DECIMAL(4,2);
    SELECT ROUND(1.0 * SUM(r.grade_point * c.credits) / SUM(c.credits), 2)
          FROM exam_result r
          JOIN enrollment e       ON e.enrollment_id = r.enrollment_id
          JOIN course_offering o  ON o.offering_id   = e.offering_id
          JOIN course c           ON c.course_id     = o.course_id
         WHERE e.student_id = p_student_id
      INTO v_cgpa;
    RETURN v_cgpa;
END$$

DELIMITER ;

-- =====================================================================
-- TRIGGERS : rules the database checks by itself
-- =====================================================================
DELIMITER $$

-- T1. Before a student joins a class: the student must be active, the course
--     must be in the student's programme, and the class must not be full
CREATE TRIGGER trg_enrollment_check
BEFORE INSERT ON enrollment
FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(10);
    DECLARE v_program INT;
    DECLARE v_max INT;
    DECLARE v_count INT;
    SELECT status, program_id INTO v_status, v_program FROM student WHERE student_id = NEW.student_id;
    IF NEW.status = 'Enrolled' AND v_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Student is not active';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM course_offering o
                     JOIN program_course pc ON pc.course_id = o.course_id
                    WHERE o.offering_id = NEW.offering_id AND pc.program_id = v_program) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This course is not part of the student''s programme';
    END IF;
    SELECT max_students INTO v_max FROM course_offering WHERE offering_id = NEW.offering_id;
    SELECT COUNT(*) INTO v_count FROM enrollment
     WHERE offering_id = NEW.offering_id AND status IN ('Enrolled', 'Completed');
    IF v_count >= v_max THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This class is full';
    END IF;
END$$

-- T2 and T3. Work out the grade and grade point whenever marks are saved or changed
CREATE TRIGGER trg_result_grade_insert
BEFORE INSERT ON exam_result
FOR EACH ROW
BEGIN
    SET NEW.grade       = fn_grade(NEW.internal_marks + NEW.external_marks);
    SET NEW.grade_point = fn_grade_point(NEW.internal_marks + NEW.external_marks);
END$$

CREATE TRIGGER trg_result_grade_update
BEFORE UPDATE ON exam_result
FOR EACH ROW
BEGIN
    SET NEW.grade       = fn_grade(NEW.internal_marks + NEW.external_marks);
    SET NEW.grade_point = fn_grade_point(NEW.internal_marks + NEW.external_marks);
END$$

-- T4. Once a result is saved, mark that enrollment as Completed
CREATE TRIGGER trg_result_complete
AFTER INSERT ON exam_result
FOR EACH ROW
BEGIN
    UPDATE enrollment SET status = 'Completed'
     WHERE enrollment_id = NEW.enrollment_id AND status = 'Enrolled';
END$$

-- T5. Hostel rules: boys only in boys' hostels, girls only in girls' hostels,
--     and no more students than the hostel can hold in a semester
CREATE TRIGGER trg_hostel_check
BEFORE INSERT ON hostel_allotment
FOR EACH ROW
BEGIN
    DECLARE v_gender CHAR(1);
    DECLARE v_type VARCHAR(5);
    DECLARE v_capacity INT;
    DECLARE v_count INT;
    SELECT gender INTO v_gender FROM student WHERE student_id = NEW.student_id;
    SELECT hostel_type, capacity INTO v_type, v_capacity FROM hostel WHERE hostel_id = NEW.hostel_id;
    IF (v_type = 'Boys' AND v_gender <> 'M') OR (v_type = 'Girls' AND v_gender <> 'F') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Student cannot be placed in this hostel';
    END IF;
    SELECT COUNT(*) INTO v_count FROM hostel_allotment
     WHERE hostel_id = NEW.hostel_id AND term_id = NEW.term_id;
    IF v_count >= v_capacity THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Hostel is full for this semester';
    END IF;
END$$

DELIMITER ;

-- =====================================================================
-- SAMPLE DATA
-- (triggers are already active: every enrollment and hostel allotment below
--  passed the rules, and grades are filled in automatically from the marks)
-- =====================================================================

-- Schools (4 rows)
INSERT INTO school (school_id, school_name, building, established_year) VALUES
    (1, 'School of Engineering & Technology', 'Block A', 2008),
    (2, 'School of Computer Applications', 'Block B', 2010),
    (3, 'School of Management', 'Block C', 2009),
    (4, 'School of Sciences & Humanities', 'Block D', 2008);

-- Departments (7 rows)
INSERT INTO department (dept_id, dept_name, dept_code, school_id) VALUES
    (1, 'Computer Science & Engineering', 'CSE', 1),
    (2, 'Electronics & Communication Engineering', 'ECE', 1),
    (3, 'Computer Applications', 'CA', 2),
    (4, 'Management Studies', 'MGT', 3),
    (5, 'Mathematics', 'MATH', 4),
    (6, 'Physics', 'PHY', 4),
    (7, 'English & Humanities', 'HUM', 4);

-- Programmes (6 rows)
INSERT INTO program (program_id, program_name, program_code, dept_id, degree_level, duration_years, total_seats, annual_fee) VALUES
    (1, 'B.Tech Computer Science & Engineering', 'BTCSE', 1, 'UG', 4, 120, 180000.00),
    (2, 'B.Tech Electronics & Communication', 'BTECE', 2, 'UG', 4, 60, 160000.00),
    (3, 'Bachelor of Computer Applications', 'BCA', 3, 'UG', 3, 60, 110000.00),
    (4, 'Master of Computer Applications', 'MCA', 3, 'PG', 2, 60, 130000.00),
    (5, 'Bachelor of Business Administration', 'BBA', 4, 'UG', 3, 60, 120000.00),
    (6, 'Master of Business Administration', 'MBA', 4, 'PG', 2, 60, 220000.00);

-- Faculty (21 rows)
INSERT INTO faculty (faculty_id, emp_code, first_name, last_name, gender, date_of_birth, email, phone, dept_id, designation, qualification, joining_date, monthly_salary, status) VALUES
    (1, 'RBUF001', 'Rajendra', 'Prasad', 'M', '1969-06-08', 'rajendra.prasad@rbu.example', '9871000001', 1, 'Professor', 'Ph.D. (Computer Science)', '2009-07-01', 187500.00, 'Active'),
    (2, 'RBUF002', 'Sunita', 'Bhargava', 'F', '1970-11-15', 'sunita.bhargava@rbu.example', '9871000002', 1, 'Associate Professor', 'Ph.D. (Computer Science)', '2012-08-01', 145000.00, 'Active'),
    (3, 'RBUF003', 'Amit', 'Kaushik', 'M', '1971-04-22', 'amit.kaushik@rbu.example', '9871000003', 1, 'Assistant Professor', 'M.Tech (CSE)', '2017-07-15', 102500.00, 'Active'),
    (4, 'RBUF004', 'Nupur', 'Agrawal', 'F', '1972-09-02', 'nupur.agrawal@rbu.example', '9871000004', 1, 'Assistant Professor', 'M.Tech (CSE)', '2019-01-10', 105000.00, 'Active'),
    (5, 'RBUF005', 'Varun', 'Sachdeva', 'M', '1973-02-09', 'varun.sachdeva@rbu.example', '9871000005', 1, 'Assistant Professor', 'M.Tech (AI)', '2022-07-18', 95000.00, 'Active'),
    (6, 'RBUF006', 'Mahesh', 'Kulshrestha', 'M', '1974-07-16', 'mahesh.kulshrestha@rbu.example', '9871000006', 2, 'Professor', 'Ph.D. (Electronics)', '2010-07-01', 187500.00, 'Active'),
    (7, 'RBUF007', 'Ritika', 'Bahl', 'F', '1975-12-23', 'ritika.bahl@rbu.example', '9871000007', 2, 'Assistant Professor', 'M.Tech (VLSI)', '2016-07-20', 100000.00, 'Active'),
    (8, 'RBUF008', 'Sandeep', 'Rathi', 'M', '1976-05-03', 'sandeep.rathi@rbu.example', '9871000008', 2, 'Assistant Professor', 'M.Tech (ECE)', '2020-08-03', 102500.00, 'Active'),
    (9, 'RBUF009', 'Kiran', 'Dhingra', 'F', '1977-10-10', 'kiran.dhingra@rbu.example', '9871000009', 3, 'Professor', 'Ph.D. (Computer Applications)', '2011-07-01', 195000.00, 'Active'),
    (10, 'RBUF010', 'Akhilesh', 'Tomar', 'M', '1978-03-17', 'akhilesh.tomar@rbu.example', '9871000010', 3, 'Associate Professor', 'Ph.D. (Machine Learning)', '2014-08-11', 140000.00, 'Active'),
    (11, 'RBUF011', 'Shalini', 'Vats', 'F', '1979-08-24', 'shalini.vats@rbu.example', '9871000011', 3, 'Assistant Professor', 'MCA, UGC-NET', '2018-07-16', 97500.00, 'Active'),
    (12, 'RBUF012', 'Pradeep', 'Bisht', 'M', '1980-01-04', 'pradeep.bisht@rbu.example', '9871000012', 3, 'Assistant Professor', 'M.Tech (Data Science)', '2021-01-04', 100000.00, 'Active'),
    (13, 'RBUF013', 'Anuradha', 'Sen', 'F', '1981-06-11', 'anuradha.sen@rbu.example', '9871000013', 4, 'Professor', 'Ph.D. (Management)', '2009-08-01', 192500.00, 'Active'),
    (14, 'RBUF014', 'Vivek', 'Ahluwalia', 'M', '1982-11-18', 'vivek.ahluwalia@rbu.example', '9871000014', 4, 'Associate Professor', 'Ph.D. (Finance)', '2013-07-15', 150000.00, 'Active'),
    (15, 'RBUF015', 'Mansi', 'Goyal', 'F', '1983-04-25', 'mansi.goyal@rbu.example', '9871000015', 4, 'Assistant Professor', 'MBA, UGC-NET', '2019-07-22', 95000.00, 'Active'),
    (16, 'RBUF016', 'Tarun', 'Mehrotra', 'M', '1984-09-05', 'tarun.mehrotra@rbu.example', '9871000016', 4, 'Assistant Professor', 'MBA (Marketing)', '2021-08-02', 97500.00, 'Active'),
    (17, 'RBUF017', 'Hemant', 'Joshi', 'M', '1985-02-12', 'hemant.joshi@rbu.example', '9871000017', 5, 'Professor', 'Ph.D. (Mathematics)', '2008-07-01', 190000.00, 'Active'),
    (18, 'RBUF018', 'Priti', 'Chawla', 'F', '1986-07-19', 'priti.chawla@rbu.example', '9871000018', 5, 'Assistant Professor', 'M.Sc., Ph.D. (Statistics)', '2015-07-13', 102500.00, 'Active'),
    (19, 'RBUF019', 'Kamal', 'Nayyar', 'M', '1987-12-26', 'kamal.nayyar@rbu.example', '9871000019', 5, 'Assistant Professor', 'M.Sc. (Mathematics)', '2020-07-20', 105000.00, 'Active'),
    (20, 'RBUF020', 'Deepa', 'Sharma', 'F', '1968-05-06', 'deepa.sharma@rbu.example', '9871000020', 6, 'Associate Professor', 'Ph.D. (Physics)', '2012-07-16', 140000.00, 'Active'),
    (21, 'RBUF021', 'Arpita', 'Banerjee', 'F', '1969-10-13', 'arpita.banerjee@rbu.example', '9871000021', 7, 'Assistant Professor', 'M.A. (English), Ph.D.', '2016-08-01', 97500.00, 'Active');

-- Deans and heads of department
UPDATE school SET dean_faculty_id = 1 WHERE school_id = 1;
UPDATE school SET dean_faculty_id = 9 WHERE school_id = 2;
UPDATE school SET dean_faculty_id = 13 WHERE school_id = 3;
UPDATE school SET dean_faculty_id = 17 WHERE school_id = 4;
UPDATE department SET hod_faculty_id = 1 WHERE dept_id = 1;
UPDATE department SET hod_faculty_id = 6 WHERE dept_id = 2;
UPDATE department SET hod_faculty_id = 9 WHERE dept_id = 3;
UPDATE department SET hod_faculty_id = 13 WHERE dept_id = 4;
UPDATE department SET hod_faculty_id = 17 WHERE dept_id = 5;
UPDATE department SET hod_faculty_id = 20 WHERE dept_id = 6;
UPDATE department SET hod_faculty_id = 21 WHERE dept_id = 7;

-- Students (2025 batch now in semester 3, 2026 batch in semester 1) (72 rows)
INSERT INTO student (student_id, enrollment_no, first_name, last_name, gender, date_of_birth, email, phone, program_id, admission_year, current_semester, city, guardian_name, guardian_phone, admission_date, status) VALUES
    (1, 'RBU25BTCSE001', 'Kritika', 'Bose', 'F', '2008-04-20', 'kritika.bose1@student.rbu.example', '9910000001', 1, 2025, 3, 'Agra', 'Kunal Bose', '9800000001', '2025-07-07', 'Active'),
    (2, 'RBU25BTCSE002', 'Aryan', 'Dhillon', 'M', '2007-04-01', 'aryan.dhillon2@student.rbu.example', '9910000002', 1, 2025, 3, 'Agra', 'Aditya Dhillon', '9800000002', '2025-07-02', 'Active'),
    (3, 'RBU25BTCSE003', 'Aadhya', 'Nair', 'F', '2008-11-16', 'aadhya.nair3@student.rbu.example', '9910000003', 1, 2025, 1, 'Chandigarh', 'Kabir Nair', '9800000003', '2025-07-04', 'Dropped'),
    (4, 'RBU25BTCSE004', 'Utkarsh', 'Tyagi', 'M', '2008-12-11', 'utkarsh.tyagi4@student.rbu.example', '9910000004', 1, 2025, 3, 'Noida', 'Kunal Tyagi', '9800000004', '2025-07-09', 'Active'),
    (5, 'RBU25BTCSE005', 'Muskan', 'Joshi', 'F', '2007-01-28', 'muskan.joshi5@student.rbu.example', '9910000005', 1, 2025, 3, 'Patna', 'Rudra Joshi', '9800000005', '2025-07-06', 'Active'),
    (6, 'RBU25BTCSE006', 'Aryan', 'Negi', 'M', '2007-09-26', 'aryan.negi6@student.rbu.example', '9910000006', 1, 2025, 3, 'Agra', 'Yash Negi', '9800000006', '2025-07-07', 'Active'),
    (7, 'RBU25BTECE001', 'Rohan', 'Thakur', 'M', '2007-09-17', 'rohan.thakur7@student.rbu.example', '9910000007', 2, 2025, 3, 'Delhi', 'Parth Thakur', '9800000007', '2025-07-04', 'Active'),
    (8, 'RBU25BTECE002', 'Krishna', 'Kumar', 'M', '2007-03-16', 'krishna.kumar8@student.rbu.example', '9910000008', 2, 2025, 3, 'Gurugram', 'Arjun Kumar', '9800000008', '2025-07-11', 'Active'),
    (9, 'RBU25BTECE003', 'Rishabh', 'Siddiqui', 'M', '2007-09-13', 'rishabh.siddiqui9@student.rbu.example', '9910000009', 2, 2025, 3, 'Chandigarh', 'Atharv Siddiqui', '9800000009', '2025-07-09', 'Active'),
    (10, 'RBU25BTECE004', 'Mayank', 'Kumar', 'M', '2008-05-27', 'mayank.kumar10@student.rbu.example', '9910000010', 2, 2025, 3, 'Faridabad', 'Aarav Kumar', '9800000010', '2025-07-01', 'Active'),
    (11, 'RBU25BTECE005', 'Kavya', 'Iyer', 'F', '2007-06-07', 'kavya.iyer11@student.rbu.example', '9910000011', 2, 2025, 3, 'Faridabad', 'Manoj Iyer', '9800000011', '2025-07-08', 'Active'),
    (12, 'RBU25BTECE006', 'Gaurav', 'Gill', 'M', '2008-05-11', 'gaurav.gill12@student.rbu.example', '9910000012', 2, 2025, 3, 'Jaipur', 'Arjun Gill', '9800000012', '2025-07-08', 'Active'),
    (13, 'RBU25BCA001', 'Rohan', 'Nair', 'M', '2008-07-27', 'rohan.nair13@student.rbu.example', '9910000013', 3, 2025, 3, 'Patna', 'Yash Nair', '9800000013', '2025-07-02', 'Active'),
    (14, 'RBU25BCA002', 'Anika', 'Thakur', 'F', '2008-08-01', 'anika.thakur14@student.rbu.example', '9910000014', 3, 2025, 3, 'Noida', 'Aarav Thakur', '9800000014', '2025-07-08', 'Active'),
    (15, 'RBU25BCA003', 'Reyansh', 'Pandey', 'M', '2008-02-20', 'reyansh.pandey15@student.rbu.example', '9910000015', 3, 2025, 3, 'Delhi', 'Vinod Pandey', '9800000015', '2025-07-09', 'Active'),
    (16, 'RBU25BCA004', 'Atharv', 'Sharma', 'M', '2007-11-19', 'atharv.sharma16@student.rbu.example', '9910000016', 3, 2025, 3, 'Agra', 'Vinod Sharma', '9800000016', '2025-07-15', 'Active'),
    (17, 'RBU25BCA005', 'Aryan', 'Bisht', 'M', '2008-08-19', 'aryan.bisht17@student.rbu.example', '9910000017', 3, 2025, 3, 'Ghaziabad', 'Naman Bisht', '9800000017', '2025-07-15', 'Active'),
    (18, 'RBU25BCA006', 'Myra', 'Bisht', 'F', '2007-09-14', 'myra.bisht18@student.rbu.example', '9910000018', 3, 2025, 3, 'Dehradun', 'Sai Bisht', '9800000018', '2025-07-09', 'Active'),
    (19, 'RBU25MCA001', 'Lakshay', 'Sharma', 'M', '2004-07-03', 'lakshay.sharma19@student.rbu.example', '9910000019', 4, 2025, 3, 'Delhi', 'Rudra Sharma', '9800000019', '2025-07-11', 'Active'),
    (20, 'RBU25MCA002', 'Kritika', 'Reddy', 'F', '2003-11-10', 'kritika.reddy20@student.rbu.example', '9910000020', 4, 2025, 3, 'Jaipur', 'Kabir Reddy', '9800000020', '2025-07-15', 'Suspended'),
    (21, 'RBU25MCA003', 'Muskan', 'Sandhu', 'F', '2004-03-19', 'muskan.sandhu21@student.rbu.example', '9910000021', 4, 2025, 3, 'Lucknow', 'Krishna Sandhu', '9800000021', '2025-07-07', 'Active'),
    (22, 'RBU25MCA004', 'Vanshika', 'Yadav', 'F', '2003-01-07', 'vanshika.yadav22@student.rbu.example', '9910000022', 4, 2025, 3, 'Chandigarh', 'Reyansh Yadav', '9800000022', '2025-07-01', 'Active'),
    (23, 'RBU25MCA005', 'Arjun', 'Nair', 'M', '2004-08-23', 'arjun.nair23@student.rbu.example', '9910000023', 4, 2025, 3, 'Chandigarh', 'Aarav Nair', '9800000023', '2025-07-03', 'Active'),
    (24, 'RBU25MCA006', 'Shaurya', 'Mishra', 'M', '2004-07-09', 'shaurya.mishra24@student.rbu.example', '9910000024', 4, 2025, 3, 'Dehradun', 'Kunal Mishra', '9800000024', '2025-07-07', 'Active'),
    (25, 'RBU25BBA001', 'Lakshay', 'Arora', 'M', '2008-06-06', 'lakshay.arora25@student.rbu.example', '9910000025', 5, 2025, 3, 'Faridabad', 'Harsh Arora', '9800000025', '2025-07-08', 'Active'),
    (26, 'RBU25BBA002', 'Myra', 'Sethi', 'F', '2007-08-04', 'myra.sethi26@student.rbu.example', '9910000026', 5, 2025, 3, 'Lucknow', 'Rohan Sethi', '9800000026', '2025-07-13', 'Active'),
    (27, 'RBU25BBA003', 'Aadhya', 'Saxena', 'F', '2008-01-03', 'aadhya.saxena27@student.rbu.example', '9910000027', 5, 2025, 3, 'Jaipur', 'Rajesh Saxena', '9800000027', '2025-07-06', 'Active'),
    (28, 'RBU25BBA004', 'Rudra', 'Verma', 'M', '2007-03-12', 'rudra.verma28@student.rbu.example', '9910000028', 5, 2025, 3, 'Lucknow', 'Sanjay Verma', '9800000028', '2025-07-10', 'Active'),
    (29, 'RBU25BBA005', 'Dhruv', 'Negi', 'M', '2007-09-25', 'dhruv.negi29@student.rbu.example', '9910000029', 5, 2025, 3, 'Agra', 'Anil Negi', '9800000029', '2025-07-04', 'Active'),
    (30, 'RBU25BBA006', 'Shaurya', 'Rawat', 'M', '2007-02-14', 'shaurya.rawat30@student.rbu.example', '9910000030', 5, 2025, 3, 'Ghaziabad', 'Arjun Rawat', '9800000030', '2025-07-11', 'Active'),
    (31, 'RBU25MBA001', 'Khushi', 'Tiwari', 'F', '2004-09-11', 'khushi.tiwari31@student.rbu.example', '9910000031', 6, 2025, 3, 'Faridabad', 'Parth Tiwari', '9800000031', '2025-07-14', 'Active'),
    (32, 'RBU25MBA002', 'Pari', 'Yadav', 'F', '2004-07-28', 'pari.yadav32@student.rbu.example', '9910000032', 6, 2025, 3, 'Faridabad', 'Dhruv Yadav', '9800000032', '2025-07-01', 'Active'),
    (33, 'RBU25MBA003', 'Navya', 'Verma', 'F', '2003-02-04', 'navya.verma33@student.rbu.example', '9910000033', 6, 2025, 3, 'Chandigarh', 'Kunal Verma', '9800000033', '2025-07-10', 'Active'),
    (34, 'RBU25MBA004', 'Muskan', 'Gupta', 'F', '2003-06-20', 'muskan.gupta34@student.rbu.example', '9910000034', 6, 2025, 3, 'Gurugram', 'Naman Gupta', '9800000034', '2025-07-08', 'Active'),
    (35, 'RBU25MBA005', 'Mehak', 'Negi', 'F', '2003-09-22', 'mehak.negi35@student.rbu.example', '9910000035', 6, 2025, 3, 'Faridabad', 'Ayush Negi', '9800000035', '2025-07-05', 'Active'),
    (36, 'RBU25MBA006', 'Gaurav', 'Verma', 'M', '2003-12-11', 'gaurav.verma36@student.rbu.example', '9910000036', 6, 2025, 3, 'Faridabad', 'Anil Verma', '9800000036', '2025-07-13', 'Active'),
    (37, 'RBU26BTCSE001', 'Ishaan', 'Arora', 'M', '2008-06-19', 'ishaan.arora37@student.rbu.example', '9910000037', 1, 2026, 1, 'Delhi', 'Kunal Arora', '9800000037', '2026-07-06', 'Active'),
    (38, 'RBU26BTCSE002', 'Kabir', 'Negi', 'M', '2009-01-05', 'kabir.negi38@student.rbu.example', '9910000038', 1, 2026, 1, 'Lucknow', 'Rudra Negi', '9800000038', '2026-07-10', 'Active'),
    (39, 'RBU26BTCSE003', 'Naman', 'Verma', 'M', '2008-10-05', 'naman.verma39@student.rbu.example', '9910000039', 1, 2026, 1, 'Meerut', 'Dhruv Verma', '9800000039', '2026-07-07', 'Active'),
    (40, 'RBU26BTCSE004', 'Shaurya', 'Tiwari', 'M', '2009-11-23', 'shaurya.tiwari40@student.rbu.example', '9910000040', 1, 2026, 1, 'Lucknow', 'Sanjay Tiwari', '9800000040', '2026-07-09', 'Active'),
    (41, 'RBU26BTCSE005', 'Pari', 'Joshi', 'F', '2009-01-01', 'pari.joshi41@student.rbu.example', '9910000041', 1, 2026, 1, 'Faridabad', 'Kunal Joshi', '9800000041', '2026-07-08', 'Active'),
    (42, 'RBU26BTCSE006', 'Aditi', 'Dhillon', 'F', '2009-03-18', 'aditi.dhillon42@student.rbu.example', '9910000042', 1, 2026, 1, 'Delhi', 'Rajesh Dhillon', '9800000042', '2026-07-14', 'Active'),
    (43, 'RBU26BTECE001', 'Rohan', 'Goel', 'M', '2008-01-22', 'rohan.goel43@student.rbu.example', '9910000043', 2, 2026, 1, 'Delhi', 'Rajesh Goel', '9800000043', '2026-07-04', 'Active'),
    (44, 'RBU26BTECE002', 'Atharv', 'Rana', 'M', '2008-04-18', 'atharv.rana44@student.rbu.example', '9910000044', 2, 2026, 1, 'Faridabad', 'Kabir Rana', '9800000044', '2026-07-14', 'Active'),
    (45, 'RBU26BTECE003', 'Khushi', 'Iyer', 'F', '2008-09-26', 'khushi.iyer45@student.rbu.example', '9910000045', 2, 2026, 1, 'Jaipur', 'Sanjay Iyer', '9800000045', '2026-07-10', 'Active'),
    (46, 'RBU26BTECE004', 'Simran', 'Sharma', 'F', '2008-09-23', 'simran.sharma46@student.rbu.example', '9910000046', 2, 2026, 1, 'Dehradun', 'Vivaan Sharma', '9800000046', '2026-07-11', 'Active'),
    (47, 'RBU26BTECE005', 'Riya', 'Jain', 'F', '2008-03-23', 'riya.jain47@student.rbu.example', '9910000047', 2, 2026, 1, 'Patna', 'Arjun Jain', '9800000047', '2026-07-15', 'Active'),
    (48, 'RBU26BTECE006', 'Naman', 'Sandhu', 'M', '2009-07-13', 'naman.sandhu48@student.rbu.example', '9910000048', 2, 2026, 1, 'Lucknow', 'Rohan Sandhu', '9800000048', '2026-07-13', 'Active'),
    (49, 'RBU26BCA001', 'Kabir', 'Bose', 'M', '2009-02-05', 'kabir.bose49@student.rbu.example', '9910000049', 3, 2026, 1, 'Patna', 'Ayush Bose', '9800000049', '2026-07-06', 'Active'),
    (50, 'RBU26BCA002', 'Ayush', 'Mishra', 'M', '2008-05-18', 'ayush.mishra50@student.rbu.example', '9910000050', 3, 2026, 1, 'Faridabad', 'Rudra Mishra', '9800000050', '2026-07-03', 'Active'),
    (51, 'RBU26BCA003', 'Ayush', 'Sharma', 'M', '2008-07-12', 'ayush.sharma51@student.rbu.example', '9910000051', 3, 2026, 1, 'Lucknow', 'Reyansh Sharma', '9800000051', '2026-07-12', 'Active'),
    (52, 'RBU26BCA004', 'Kabir', 'Verma', 'M', '2009-09-22', 'kabir.verma52@student.rbu.example', '9910000052', 3, 2026, 1, 'Patna', 'Rajesh Verma', '9800000052', '2026-07-13', 'Active'),
    (53, 'RBU26BCA005', 'Khushi', 'Yadav', 'F', '2008-05-07', 'khushi.yadav53@student.rbu.example', '9910000053', 3, 2026, 1, 'Lucknow', 'Sai Yadav', '9800000053', '2026-07-10', 'Active'),
    (54, 'RBU26BCA006', 'Aryan', 'Rawat', 'M', '2009-07-09', 'aryan.rawat54@student.rbu.example', '9910000054', 3, 2026, 1, 'Agra', 'Atharv Rawat', '9800000054', '2026-07-11', 'Active'),
    (55, 'RBU26MCA001', 'Simran', 'Das', 'F', '2005-09-17', 'simran.das55@student.rbu.example', '9910000055', 4, 2026, 1, 'Gurugram', 'Rudra Das', '9800000055', '2026-07-11', 'Active'),
    (56, 'RBU26MCA002', 'Saanvi', 'Chauhan', 'F', '2004-05-09', 'saanvi.chauhan56@student.rbu.example', '9910000056', 4, 2026, 1, 'Chandigarh', 'Ishaan Chauhan', '9800000056', '2026-07-03', 'Active'),
    (57, 'RBU26MCA003', 'Kritika', 'Gill', 'F', '2004-06-24', 'kritika.gill57@student.rbu.example', '9910000057', 4, 2026, 1, 'Chandigarh', 'Yash Gill', '9800000057', '2026-07-07', 'Active'),
    (58, 'RBU26MCA004', 'Utkarsh', 'Mittal', 'M', '2004-10-13', 'utkarsh.mittal58@student.rbu.example', '9910000058', 4, 2026, 1, 'Gurugram', 'Sai Mittal', '9800000058', '2026-07-08', 'Active'),
    (59, 'RBU26MCA005', 'Shaurya', 'Kumar', 'M', '2004-06-27', 'shaurya.kumar59@student.rbu.example', '9910000059', 4, 2026, 1, 'Noida', 'Kabir Kumar', '9800000059', '2026-07-05', 'Active'),
    (60, 'RBU26MCA006', 'Aditi', 'Khanna', 'F', '2005-06-05', 'aditi.khanna60@student.rbu.example', '9910000060', 4, 2026, 1, 'Lucknow', 'Vinod Khanna', '9800000060', '2026-07-02', 'Active'),
    (61, 'RBU26BBA001', 'Nandini', 'Iyer', 'F', '2008-07-01', 'nandini.iyer61@student.rbu.example', '9910000061', 5, 2026, 1, 'Lucknow', 'Manoj Iyer', '9800000061', '2026-07-06', 'Active'),
    (62, 'RBU26BBA002', 'Aryan', 'Siddiqui', 'M', '2009-07-12', 'aryan.siddiqui62@student.rbu.example', '9910000062', 5, 2026, 1, 'Chandigarh', 'Kabir Siddiqui', '9800000062', '2026-07-01', 'Active'),
    (63, 'RBU26BBA003', 'Rudra', 'Sharma', 'M', '2008-09-23', 'rudra.sharma63@student.rbu.example', '9910000063', 5, 2026, 1, 'Faridabad', 'Sai Sharma', '9800000063', '2026-07-06', 'Active'),
    (64, 'RBU26BBA004', 'Rishabh', 'Reddy', 'M', '2008-01-02', 'rishabh.reddy64@student.rbu.example', '9910000064', 5, 2026, 1, 'Gurugram', 'Rajesh Reddy', '9800000064', '2026-07-02', 'Active'),
    (65, 'RBU26BBA005', 'Kunal', 'Sethi', 'M', '2009-04-26', 'kunal.sethi65@student.rbu.example', '9910000065', 5, 2026, 1, 'Jaipur', 'Rohan Sethi', '9800000065', '2026-07-05', 'Active'),
    (66, 'RBU26BBA006', 'Ayush', 'Siddiqui', 'M', '2009-02-05', 'ayush.siddiqui66@student.rbu.example', '9910000066', 5, 2026, 1, 'Meerut', 'Ishaan Siddiqui', '9800000066', '2026-07-08', 'Active'),
    (67, 'RBU26MBA001', 'Mehak', 'Mishra', 'F', '2004-02-19', 'mehak.mishra67@student.rbu.example', '9910000067', 6, 2026, 1, 'Dehradun', 'Manoj Mishra', '9800000067', '2026-07-09', 'Active'),
    (68, 'RBU26MBA002', 'Pari', 'Thakur', 'F', '2005-03-18', 'pari.thakur68@student.rbu.example', '9910000068', 6, 2026, 1, 'Patna', 'Rohan Thakur', '9800000068', '2026-07-04', 'Active'),
    (69, 'RBU26MBA003', 'Rishabh', 'Goel', 'M', '2004-06-11', 'rishabh.goel69@student.rbu.example', '9910000069', 6, 2026, 1, 'Agra', 'Yash Goel', '9800000069', '2026-07-05', 'Active'),
    (70, 'RBU26MBA004', 'Aditi', 'Das', 'F', '2005-01-16', 'aditi.das70@student.rbu.example', '9910000070', 6, 2026, 1, 'Meerut', 'Shaurya Das', '9800000070', '2026-07-14', 'Active'),
    (71, 'RBU26MBA005', 'Ayush', 'Jain', 'M', '2004-09-27', 'ayush.jain71@student.rbu.example', '9910000071', 6, 2026, 1, 'Patna', 'Ayush Jain', '9800000071', '2026-07-05', 'Active'),
    (72, 'RBU26MBA006', 'Saanvi', 'Bose', 'F', '2004-08-20', 'saanvi.bose72@student.rbu.example', '9910000072', 6, 2026, 1, 'Noida', 'Rohan Bose', '9800000072', '2026-07-09', 'Active');

-- Courses (61 rows)
INSERT INTO course (course_id, course_code, course_name, dept_id, credits, course_type) VALUES
    (1, 'MA101', 'Engineering Mathematics I', 5, 4, 'Theory'),
    (2, 'PH101', 'Engineering Physics', 6, 4, 'Theory'),
    (3, 'CS101', 'Programming in C', 1, 4, 'Theory'),
    (4, 'HU101', 'Communication Skills', 7, 2, 'Theory'),
    (5, 'MA102', 'Engineering Mathematics II', 5, 4, 'Theory'),
    (6, 'CS102', 'Data Structures', 1, 4, 'Theory'),
    (7, 'EC102', 'Basic Electronics', 2, 4, 'Theory'),
    (8, 'CS103', 'Programming Lab', 1, 2, 'Lab'),
    (9, 'CS201', 'Database Management Systems', 1, 4, 'Theory'),
    (10, 'CS202', 'Object Oriented Programming with Java', 1, 4, 'Theory'),
    (11, 'MA201', 'Discrete Mathematics', 5, 4, 'Theory'),
    (12, 'CS204', 'Computer Organization', 1, 4, 'Theory'),
    (13, 'EC101', 'Circuit Theory', 2, 4, 'Theory'),
    (14, 'EC103', 'Electronics Lab', 2, 2, 'Lab'),
    (15, 'EC201', 'Analog Electronics', 2, 4, 'Theory'),
    (16, 'EC202', 'Digital Electronics', 2, 4, 'Theory'),
    (17, 'EC203', 'Signals and Systems', 2, 4, 'Theory'),
    (18, 'MA202', 'Probability and Statistics', 5, 4, 'Theory'),
    (19, 'CA101', 'Computer Fundamentals', 3, 4, 'Theory'),
    (20, 'CA102', 'C Programming', 3, 4, 'Theory'),
    (21, 'MA111', 'Business Mathematics', 5, 4, 'Theory'),
    (22, 'CA103', 'Data Structures using C', 3, 4, 'Theory'),
    (23, 'CA104', 'Digital Logic', 3, 4, 'Theory'),
    (24, 'CA105', 'Web Design with HTML and CSS', 3, 4, 'Lab'),
    (25, 'CA202', 'Java Programming', 3, 4, 'Theory'),
    (26, 'CA203', 'Operating Systems', 3, 4, 'Theory'),
    (27, 'CA204', 'Python Programming', 3, 4, 'Lab'),
    (28, 'CA501', 'Advanced Data Structures', 3, 4, 'Theory'),
    (29, 'CA502', 'Computer Networks', 3, 4, 'Theory'),
    (30, 'CA503', 'Advanced Database Systems', 3, 4, 'Theory'),
    (31, 'MA501', 'Discrete Structures', 5, 4, 'Theory'),
    (32, 'CA504', 'Software Engineering', 3, 4, 'Theory'),
    (33, 'CA505', 'Web Technologies', 3, 4, 'Lab'),
    (34, 'CA506', 'Machine Learning', 3, 4, 'Theory'),
    (35, 'CA507', 'Cloud Computing', 3, 4, 'Theory'),
    (36, 'CA601', 'Deep Learning', 3, 4, 'Theory'),
    (37, 'CA602', 'Big Data Analytics', 3, 4, 'Theory'),
    (38, 'CA603', 'Information Security', 3, 4, 'Theory'),
    (39, 'CA604', 'Mini Project', 3, 2, 'Project'),
    (40, 'MG101', 'Principles of Management', 4, 4, 'Theory'),
    (41, 'MG102', 'Business Economics', 4, 4, 'Theory'),
    (42, 'MG103', 'Financial Accounting', 4, 4, 'Theory'),
    (43, 'MG104', 'Organizational Behaviour', 4, 4, 'Theory'),
    (44, 'MG105', 'Business Statistics', 4, 4, 'Theory'),
    (45, 'MG106', 'Computer Applications in Business', 4, 2, 'Lab'),
    (46, 'MG201', 'Marketing Management', 4, 4, 'Theory'),
    (47, 'MG202', 'Human Resource Management', 4, 4, 'Theory'),
    (48, 'MG203', 'Cost Accounting', 4, 4, 'Theory'),
    (49, 'MG204', 'Business Law', 4, 4, 'Theory'),
    (50, 'MG501', 'Management Concepts', 4, 4, 'Theory'),
    (51, 'MG502', 'Managerial Economics', 4, 4, 'Theory'),
    (52, 'MG503', 'Accounting for Managers', 4, 4, 'Theory'),
    (53, 'MG504', 'Business Communication', 4, 2, 'Theory'),
    (54, 'MG505', 'Financial Management', 4, 4, 'Theory'),
    (55, 'MG506', 'Marketing Strategy', 4, 4, 'Theory'),
    (56, 'MG507', 'Operations Management', 4, 4, 'Theory'),
    (57, 'MG508', 'Research Methodology', 4, 4, 'Theory'),
    (58, 'MG601', 'Strategic Management', 4, 4, 'Theory'),
    (59, 'MG602', 'Digital Marketing', 4, 4, 'Theory'),
    (60, 'MG603', 'Investment Analysis', 4, 4, 'Theory'),
    (61, 'MG604', 'Summer Internship Project', 4, 4, 'Project');

-- Syllabus: courses in each semester of each programme (72 rows)
INSERT INTO program_course (program_id, course_id, semester_no) VALUES
    (1, 1, 1),
    (1, 2, 1),
    (1, 3, 1),
    (1, 4, 1),
    (1, 5, 2),
    (1, 6, 2),
    (1, 7, 2),
    (1, 8, 2),
    (1, 9, 3),
    (1, 10, 3),
    (1, 11, 3),
    (1, 12, 3),
    (2, 1, 1),
    (2, 2, 1),
    (2, 3, 1),
    (2, 4, 1),
    (2, 5, 2),
    (2, 13, 2),
    (2, 7, 2),
    (2, 14, 2),
    (2, 15, 3),
    (2, 16, 3),
    (2, 17, 3),
    (2, 18, 3),
    (3, 19, 1),
    (3, 20, 1),
    (3, 21, 1),
    (3, 4, 1),
    (3, 22, 2),
    (3, 23, 2),
    (3, 24, 2),
    (3, 18, 2),
    (3, 9, 3),
    (3, 25, 3),
    (3, 26, 3),
    (3, 27, 3),
    (4, 28, 1),
    (4, 29, 1),
    (4, 30, 1),
    (4, 31, 1),
    (4, 32, 2),
    (4, 33, 2),
    (4, 34, 2),
    (4, 35, 2),
    (4, 36, 3),
    (4, 37, 3),
    (4, 38, 3),
    (4, 39, 3),
    (5, 40, 1),
    (5, 41, 1),
    (5, 21, 1),
    (5, 4, 1),
    (5, 42, 2),
    (5, 43, 2),
    (5, 44, 2),
    (5, 45, 2),
    (5, 46, 3),
    (5, 47, 3),
    (5, 48, 3),
    (5, 49, 3),
    (6, 50, 1),
    (6, 51, 1),
    (6, 52, 1),
    (6, 53, 1),
    (6, 54, 2),
    (6, 55, 2),
    (6, 56, 2),
    (6, 57, 2),
    (6, 58, 3),
    (6, 59, 3),
    (6, 60, 3),
    (6, 61, 3);

-- Semesters (3 rows)
INSERT INTO academic_term (term_id, term_name, start_date, end_date) VALUES
    (1, 'Odd Semester 2025-26', '2025-07-21', '2025-12-20'),
    (2, 'Even Semester 2025-26', '2026-01-12', '2026-05-30'),
    (3, 'Odd Semester 2026-27', '2026-07-20', '2026-12-19');

-- Classrooms (10 rows)
INSERT INTO classroom (room_id, room_number, building, capacity, room_type) VALUES
    (1, 'A-101', 'Block A', 70, 'Lecture Hall'),
    (2, 'A-102', 'Block A', 70, 'Lecture Hall'),
    (3, 'A-201', 'Block A', 40, 'Lab'),
    (4, 'B-101', 'Block B', 60, 'Lecture Hall'),
    (5, 'B-102', 'Block B', 60, 'Lecture Hall'),
    (6, 'B-201', 'Block B', 40, 'Lab'),
    (7, 'C-101', 'Block C', 60, 'Lecture Hall'),
    (8, 'C-102', 'Block C', 30, 'Seminar Room'),
    (9, 'D-101', 'Block D', 120, 'Lecture Hall'),
    (10, 'D-201', 'Block D', 40, 'Lab');

-- Classes run in each semester (79 rows)
INSERT INTO course_offering (offering_id, course_id, term_id, faculty_id, section, room_id, max_students) VALUES
    (1, 1, 1, 17, 'A', 9, 120),
    (2, 2, 1, 20, 'A', 9, 120),
    (3, 3, 1, 1, 'A', 2, 70),
    (4, 4, 1, 21, 'A', 9, 120),
    (5, 19, 1, 9, 'A', 5, 60),
    (6, 20, 1, 10, 'A', 4, 60),
    (7, 21, 1, 18, 'A', 9, 120),
    (8, 28, 1, 11, 'A', 4, 60),
    (9, 29, 1, 12, 'A', 5, 60),
    (10, 30, 1, 9, 'A', 5, 60),
    (11, 31, 1, 19, 'A', 9, 120),
    (12, 40, 1, 13, 'A', 7, 60),
    (13, 41, 1, 14, 'A', 7, 60),
    (14, 50, 1, 15, 'A', 8, 30),
    (15, 51, 1, 16, 'A', 7, 60),
    (16, 52, 1, 13, 'A', 7, 60),
    (17, 53, 1, 14, 'A', 8, 30),
    (18, 5, 2, 17, 'A', 9, 120),
    (19, 6, 2, 2, 'A', 1, 70),
    (20, 7, 2, 6, 'A', 2, 70),
    (21, 8, 2, 3, 'A', 3, 40),
    (22, 13, 2, 7, 'A', 2, 70),
    (23, 14, 2, 8, 'A', 3, 40),
    (24, 22, 2, 10, 'A', 4, 60),
    (25, 23, 2, 11, 'A', 5, 60),
    (26, 24, 2, 12, 'A', 6, 40),
    (27, 18, 2, 18, 'A', 9, 120),
    (28, 32, 2, 9, 'A', 5, 60),
    (29, 33, 2, 10, 'A', 6, 40),
    (30, 34, 2, 11, 'A', 4, 60),
    (31, 35, 2, 12, 'A', 4, 60),
    (32, 42, 2, 15, 'A', 7, 60),
    (33, 43, 2, 16, 'A', 7, 60),
    (34, 44, 2, 13, 'A', 7, 60),
    (35, 45, 2, 14, 'A', 8, 30),
    (36, 54, 2, 15, 'A', 7, 60),
    (37, 55, 2, 16, 'A', 7, 60),
    (38, 56, 2, 13, 'A', 8, 30),
    (39, 57, 2, 14, 'A', 8, 30),
    (40, 9, 3, 4, 'A', 1, 70),
    (41, 10, 3, 5, 'A', 1, 70),
    (42, 11, 3, 19, 'A', 9, 120),
    (43, 12, 3, 1, 'A', 2, 70),
    (44, 15, 3, 6, 'A', 1, 70),
    (45, 16, 3, 7, 'A', 2, 70),
    (46, 17, 3, 8, 'A', 1, 70),
    (47, 18, 3, 17, 'A', 9, 120),
    (48, 25, 3, 9, 'A', 4, 60),
    (49, 26, 3, 10, 'A', 4, 60),
    (50, 27, 3, 11, 'A', 6, 40),
    (51, 36, 3, 12, 'A', 4, 60),
    (52, 37, 3, 9, 'A', 5, 60),
    (53, 38, 3, 10, 'A', 5, 60),
    (54, 39, 3, 11, 'A', 4, 60),
    (55, 46, 3, 15, 'A', 8, 30),
    (56, 47, 3, 16, 'A', 7, 60),
    (57, 48, 3, 13, 'A', 8, 30),
    (58, 49, 3, 14, 'A', 7, 60),
    (59, 58, 3, 15, 'A', 8, 30),
    (60, 59, 3, 16, 'A', 8, 30),
    (61, 60, 3, 13, 'A', 7, 60),
    (62, 61, 3, 14, 'A', 8, 30),
    (63, 1, 3, 18, 'A', 9, 120),
    (64, 2, 3, 20, 'A', 9, 120),
    (65, 3, 3, 2, 'A', 2, 70),
    (66, 4, 3, 21, 'A', 9, 120),
    (67, 19, 3, 12, 'A', 4, 60),
    (68, 20, 3, 9, 'A', 4, 60),
    (69, 21, 3, 19, 'A', 9, 120),
    (70, 28, 3, 10, 'A', 5, 60),
    (71, 29, 3, 11, 'A', 5, 60),
    (72, 30, 3, 12, 'A', 4, 60),
    (73, 31, 3, 17, 'A', 9, 120),
    (74, 40, 3, 15, 'A', 7, 60),
    (75, 41, 3, 16, 'A', 7, 60),
    (76, 50, 3, 13, 'A', 8, 30),
    (77, 51, 3, 14, 'A', 8, 30),
    (78, 52, 3, 15, 'A', 7, 60),
    (79, 53, 3, 16, 'A', 7, 60);

-- Enrollments with attendance (568 rows)
INSERT INTO enrollment (enrollment_id, student_id, offering_id, enrolled_on, status, classes_held, classes_attended) VALUES
    (1, 1, 1, '2025-07-16', 'Completed', 47, 41),
    (2, 1, 2, '2025-07-17', 'Completed', 47, 38),
    (3, 1, 3, '2025-07-16', 'Completed', 51, 49),
    (4, 1, 4, '2025-07-19', 'Completed', 47, 42),
    (5, 1, 18, '2026-01-11', 'Completed', 47, 44),
    (6, 1, 19, '2026-01-11', 'Completed', 47, 39),
    (7, 1, 20, '2026-01-09', 'Completed', 45, 38),
    (8, 1, 21, '2026-01-08', 'Completed', 45, 36),
    (9, 1, 40, '2026-07-18', 'Enrolled', 39, 31),
    (10, 1, 41, '2026-07-15', 'Enrolled', 38, 33),
    (11, 1, 42, '2026-07-19', 'Enrolled', 42, 38),
    (12, 1, 43, '2026-07-16', 'Enrolled', 38, 31),
    (13, 2, 1, '2025-07-19', 'Completed', 47, 40),
    (14, 2, 2, '2025-07-16', 'Completed', 47, 35),
    (15, 2, 3, '2025-07-15', 'Completed', 51, 41),
    (16, 2, 4, '2025-07-19', 'Completed', 47, 41),
    (17, 2, 18, '2026-01-06', 'Completed', 47, 38),
    (18, 2, 19, '2026-01-07', 'Completed', 47, 39),
    (19, 2, 20, '2026-01-07', 'Completed', 45, 33),
    (20, 2, 21, '2026-01-08', 'Completed', 45, 40),
    (21, 2, 40, '2026-07-19', 'Enrolled', 39, 35),
    (22, 2, 41, '2026-07-18', 'Enrolled', 38, 30),
    (23, 2, 42, '2026-07-18', 'Enrolled', 42, 37),
    (24, 2, 43, '2026-07-15', 'Enrolled', 38, 35),
    (25, 3, 1, '2025-07-18', 'Completed', 47, 40),
    (26, 3, 2, '2025-07-19', 'Completed', 47, 47),
    (27, 3, 3, '2025-07-17', 'Completed', 51, 43),
    (28, 3, 4, '2025-07-15', 'Completed', 47, 40),
    (29, 4, 1, '2025-07-19', 'Completed', 47, 40),
    (30, 4, 2, '2025-07-20', 'Completed', 47, 32),
    (31, 4, 3, '2025-07-18', 'Completed', 51, 46),
    (32, 4, 4, '2025-07-18', 'Completed', 47, 40),
    (33, 4, 18, '2026-01-07', 'Completed', 47, 36),
    (34, 4, 19, '2026-01-11', 'Completed', 47, 39),
    (35, 4, 20, '2026-01-11', 'Completed', 45, 37),
    (36, 4, 21, '2026-01-11', 'Completed', 45, 39),
    (37, 4, 40, '2026-07-18', 'Enrolled', 39, 34),
    (38, 4, 41, '2026-07-15', 'Enrolled', 38, 34),
    (39, 4, 42, '2026-07-14', 'Enrolled', 42, 36),
    (40, 4, 43, '2026-07-14', 'Enrolled', 38, 30),
    (41, 5, 1, '2025-07-18', 'Completed', 47, 41),
    (42, 5, 2, '2025-07-16', 'Completed', 47, 43),
    (43, 5, 3, '2025-07-15', 'Completed', 51, 46),
    (44, 5, 4, '2025-07-19', 'Completed', 47, 46),
    (45, 5, 18, '2026-01-06', 'Completed', 47, 44),
    (46, 5, 19, '2026-01-07', 'Completed', 47, 40),
    (47, 5, 20, '2026-01-11', 'Completed', 45, 43),
    (48, 5, 21, '2026-01-08', 'Completed', 45, 37),
    (49, 5, 40, '2026-07-15', 'Enrolled', 39, 30),
    (50, 5, 41, '2026-07-18', 'Enrolled', 38, 30),
    (51, 5, 42, '2026-07-19', 'Enrolled', 42, 35),
    (52, 5, 43, '2026-07-17', 'Enrolled', 38, 36),
    (53, 6, 1, '2025-07-17', 'Completed', 47, 42),
    (54, 6, 2, '2025-07-17', 'Completed', 47, 39),
    (55, 6, 3, '2025-07-17', 'Completed', 51, 51),
    (56, 6, 4, '2025-07-16', 'Completed', 47, 42),
    (57, 6, 18, '2026-01-07', 'Completed', 47, 41),
    (58, 6, 19, '2026-01-06', 'Completed', 47, 42),
    (59, 6, 20, '2026-01-09', 'Completed', 45, 41),
    (60, 6, 21, '2026-01-08', 'Completed', 45, 39),
    (61, 6, 40, '2026-07-17', 'Enrolled', 39, 27),
    (62, 6, 41, '2026-07-17', 'Enrolled', 38, 35),
    (63, 6, 42, '2026-07-16', 'Enrolled', 42, 32),
    (64, 6, 43, '2026-07-17', 'Enrolled', 38, 34),
    (65, 7, 1, '2025-07-20', 'Completed', 47, 45),
    (66, 7, 2, '2025-07-19', 'Completed', 47, 40),
    (67, 7, 3, '2025-07-19', 'Completed', 51, 51),
    (68, 7, 4, '2025-07-19', 'Completed', 47, 36),
    (69, 7, 18, '2026-01-07', 'Completed', 47, 43),
    (70, 7, 22, '2026-01-09', 'Completed', 49, 45),
    (71, 7, 20, '2026-01-08', 'Completed', 45, 37),
    (72, 7, 23, '2026-01-11', 'Completed', 46, 44),
    (73, 7, 44, '2026-07-14', 'Enrolled', 39, 32),
    (74, 7, 45, '2026-07-15', 'Enrolled', 37, 37),
    (75, 7, 46, '2026-07-14', 'Enrolled', 36, 36),
    (76, 7, 47, '2026-07-16', 'Enrolled', 42, 42),
    (77, 8, 1, '2025-07-15', 'Completed', 47, 38),
    (78, 8, 2, '2025-07-18', 'Completed', 47, 42),
    (79, 8, 3, '2025-07-16', 'Completed', 51, 45),
    (80, 8, 4, '2025-07-16', 'Completed', 47, 34),
    (81, 8, 18, '2026-01-09', 'Completed', 47, 45),
    (82, 8, 22, '2026-01-11', 'Completed', 49, 37),
    (83, 8, 20, '2026-01-10', 'Completed', 45, 33),
    (84, 8, 23, '2026-01-06', 'Completed', 46, 38),
    (85, 8, 44, '2026-07-15', 'Enrolled', 39, 34),
    (86, 8, 45, '2026-07-16', 'Enrolled', 37, 34),
    (87, 8, 46, '2026-07-16', 'Enrolled', 36, 26),
    (88, 8, 47, '2026-07-15', 'Enrolled', 42, 37),
    (89, 9, 1, '2025-07-20', 'Completed', 47, 41),
    (90, 9, 2, '2025-07-17', 'Completed', 47, 40),
    (91, 9, 3, '2025-07-15', 'Completed', 51, 35),
    (92, 9, 4, '2025-07-18', 'Completed', 47, 42),
    (93, 9, 18, '2026-01-10', 'Completed', 47, 44),
    (94, 9, 22, '2026-01-06', 'Completed', 49, 43),
    (95, 9, 20, '2026-01-08', 'Completed', 45, 42),
    (96, 9, 23, '2026-01-11', 'Completed', 46, 42),
    (97, 9, 44, '2026-07-19', 'Enrolled', 39, 28),
    (98, 9, 45, '2026-07-15', 'Enrolled', 37, 33),
    (99, 9, 46, '2026-07-18', 'Enrolled', 36, 32),
    (100, 9, 47, '2026-07-19', 'Enrolled', 42, 33),
    (101, 10, 1, '2025-07-20', 'Completed', 47, 45),
    (102, 10, 2, '2025-07-17', 'Completed', 47, 41),
    (103, 10, 3, '2025-07-15', 'Completed', 51, 46),
    (104, 10, 4, '2025-07-16', 'Completed', 47, 43),
    (105, 10, 18, '2026-01-10', 'Completed', 47, 41),
    (106, 10, 22, '2026-01-09', 'Completed', 49, 38),
    (107, 10, 20, '2026-01-11', 'Completed', 45, 41),
    (108, 10, 23, '2026-01-07', 'Completed', 46, 42),
    (109, 10, 44, '2026-07-15', 'Enrolled', 39, 30),
    (110, 10, 45, '2026-07-17', 'Enrolled', 37, 34),
    (111, 10, 46, '2026-07-15', 'Enrolled', 36, 32),
    (112, 10, 47, '2026-07-18', 'Enrolled', 42, 42),
    (113, 11, 1, '2025-07-16', 'Completed', 47, 38),
    (114, 11, 2, '2025-07-18', 'Completed', 47, 37),
    (115, 11, 3, '2025-07-15', 'Completed', 51, 43),
    (116, 11, 4, '2025-07-16', 'Completed', 47, 39),
    (117, 11, 18, '2026-01-11', 'Completed', 47, 44),
    (118, 11, 22, '2026-01-09', 'Completed', 49, 40),
    (119, 11, 20, '2026-01-09', 'Completed', 45, 40),
    (120, 11, 23, '2026-01-08', 'Completed', 46, 42),
    (121, 11, 44, '2026-07-16', 'Enrolled', 39, 39),
    (122, 11, 45, '2026-07-14', 'Enrolled', 37, 31),
    (123, 11, 46, '2026-07-16', 'Enrolled', 36, 29),
    (124, 11, 47, '2026-07-17', 'Enrolled', 42, 37),
    (125, 12, 1, '2025-07-15', 'Completed', 47, 44),
    (126, 12, 2, '2025-07-17', 'Completed', 47, 43),
    (127, 12, 3, '2025-07-15', 'Completed', 51, 45),
    (128, 12, 4, '2025-07-20', 'Completed', 47, 47),
    (129, 12, 18, '2026-01-06', 'Completed', 47, 40),
    (130, 12, 22, '2026-01-11', 'Completed', 49, 45),
    (131, 12, 20, '2026-01-07', 'Completed', 45, 37),
    (132, 12, 23, '2026-01-07', 'Completed', 46, 39),
    (133, 12, 44, '2026-07-16', 'Enrolled', 39, 35),
    (134, 12, 45, '2026-07-18', 'Enrolled', 37, 32),
    (135, 12, 46, '2026-07-19', 'Enrolled', 36, 36),
    (136, 12, 47, '2026-07-19', 'Enrolled', 42, 42),
    (137, 13, 5, '2025-07-15', 'Completed', 49, 49),
    (138, 13, 6, '2025-07-16', 'Completed', 46, 41),
    (139, 13, 7, '2025-07-18', 'Completed', 52, 47),
    (140, 13, 4, '2025-07-17', 'Completed', 47, 38),
    (141, 13, 24, '2026-01-07', 'Completed', 45, 38),
    (142, 13, 25, '2026-01-11', 'Completed', 46, 43),
    (143, 13, 26, '2026-01-06', 'Completed', 47, 37),
    (144, 13, 27, '2026-01-09', 'Completed', 50, 38),
    (145, 13, 40, '2026-07-14', 'Enrolled', 39, 35),
    (146, 13, 48, '2026-07-16', 'Enrolled', 37, 33),
    (147, 13, 49, '2026-07-17', 'Enrolled', 40, 33),
    (148, 13, 50, '2026-07-18', 'Enrolled', 37, 32),
    (149, 14, 5, '2025-07-20', 'Completed', 49, 43),
    (150, 14, 6, '2025-07-17', 'Completed', 46, 38),
    (151, 14, 7, '2025-07-18', 'Completed', 52, 52),
    (152, 14, 4, '2025-07-16', 'Completed', 47, 40),
    (153, 14, 24, '2026-01-11', 'Completed', 45, 42),
    (154, 14, 25, '2026-01-10', 'Completed', 46, 38),
    (155, 14, 26, '2026-01-10', 'Completed', 47, 41),
    (156, 14, 27, '2026-01-11', 'Completed', 50, 46),
    (157, 14, 40, '2026-07-18', 'Enrolled', 39, 32),
    (158, 14, 48, '2026-07-17', 'Enrolled', 37, 32),
    (159, 14, 49, '2026-07-15', 'Enrolled', 40, 27),
    (160, 14, 50, '2026-07-18', 'Enrolled', 37, 33),
    (161, 15, 5, '2025-07-16', 'Completed', 49, 40),
    (162, 15, 6, '2025-07-19', 'Completed', 46, 41),
    (163, 15, 7, '2025-07-19', 'Completed', 52, 52),
    (164, 15, 4, '2025-07-15', 'Completed', 47, 44),
    (165, 15, 24, '2026-01-08', 'Completed', 45, 38),
    (166, 15, 25, '2026-01-09', 'Completed', 46, 41),
    (167, 15, 26, '2026-01-11', 'Completed', 47, 41),
    (168, 15, 27, '2026-01-10', 'Completed', 50, 47),
    (169, 15, 40, '2026-07-18', 'Enrolled', 39, 39),
    (170, 15, 48, '2026-07-19', 'Enrolled', 37, 32),
    (171, 15, 49, '2026-07-17', 'Enrolled', 40, 32),
    (172, 15, 50, '2026-07-16', 'Enrolled', 37, 30),
    (173, 16, 5, '2025-07-15', 'Completed', 49, 49),
    (174, 16, 6, '2025-07-19', 'Completed', 46, 45),
    (175, 16, 7, '2025-07-15', 'Completed', 52, 40),
    (176, 16, 4, '2025-07-15', 'Completed', 47, 41),
    (177, 16, 24, '2026-01-07', 'Completed', 45, 41),
    (178, 16, 25, '2026-01-08', 'Completed', 46, 37),
    (179, 16, 26, '2026-01-11', 'Completed', 47, 35),
    (180, 16, 27, '2026-01-11', 'Completed', 50, 47),
    (181, 16, 40, '2026-07-16', 'Enrolled', 39, 36),
    (182, 16, 48, '2026-07-19', 'Enrolled', 37, 35),
    (183, 16, 49, '2026-07-17', 'Enrolled', 40, 33),
    (184, 16, 50, '2026-07-19', 'Enrolled', 37, 28),
    (185, 17, 5, '2025-07-19', 'Completed', 49, 42),
    (186, 17, 6, '2025-07-19', 'Completed', 46, 37),
    (187, 17, 7, '2025-07-16', 'Completed', 52, 50),
    (188, 17, 4, '2025-07-15', 'Completed', 47, 41),
    (189, 17, 24, '2026-01-08', 'Completed', 45, 37),
    (190, 17, 25, '2026-01-07', 'Completed', 46, 46),
    (191, 17, 26, '2026-01-10', 'Completed', 47, 38),
    (192, 17, 27, '2026-01-07', 'Completed', 50, 39),
    (193, 17, 40, '2026-07-14', 'Enrolled', 39, 33),
    (194, 17, 48, '2026-07-18', 'Enrolled', 37, 34),
    (195, 17, 49, '2026-07-17', 'Enrolled', 40, 34),
    (196, 17, 50, '2026-07-15', 'Enrolled', 37, 26),
    (197, 18, 5, '2025-07-18', 'Completed', 49, 44),
    (198, 18, 6, '2025-07-19', 'Completed', 46, 43),
    (199, 18, 7, '2025-07-17', 'Completed', 52, 43),
    (200, 18, 4, '2025-07-15', 'Completed', 47, 41),
    (201, 18, 24, '2026-01-08', 'Completed', 45, 40),
    (202, 18, 25, '2026-01-08', 'Completed', 46, 45),
    (203, 18, 26, '2026-01-11', 'Completed', 47, 40),
    (204, 18, 27, '2026-01-06', 'Completed', 50, 40),
    (205, 18, 40, '2026-07-15', 'Enrolled', 39, 34),
    (206, 18, 48, '2026-07-17', 'Enrolled', 37, 34),
    (207, 18, 49, '2026-07-14', 'Enrolled', 40, 37),
    (208, 18, 50, '2026-07-17', 'Enrolled', 37, 31),
    (209, 19, 8, '2025-07-19', 'Completed', 50, 46),
    (210, 19, 9, '2025-07-17', 'Completed', 50, 42),
    (211, 19, 10, '2025-07-20', 'Completed', 51, 44),
    (212, 19, 11, '2025-07-18', 'Completed', 49, 40),
    (213, 19, 28, '2026-01-08', 'Completed', 47, 45),
    (214, 19, 29, '2026-01-06', 'Completed', 50, 37),
    (215, 19, 30, '2026-01-11', 'Completed', 44, 44),
    (216, 19, 31, '2026-01-11', 'Completed', 52, 41),
    (217, 19, 51, '2026-07-16', 'Enrolled', 38, 38),
    (218, 19, 52, '2026-07-19', 'Enrolled', 39, 34),
    (219, 19, 53, '2026-07-18', 'Enrolled', 39, 35),
    (220, 19, 54, '2026-07-16', 'Enrolled', 40, 40),
    (221, 20, 8, '2025-07-18', 'Completed', 50, 44),
    (222, 20, 9, '2025-07-18', 'Completed', 50, 44),
    (223, 20, 10, '2025-07-20', 'Completed', 51, 39),
    (224, 20, 11, '2025-07-17', 'Completed', 49, 36),
    (225, 20, 28, '2026-01-11', 'Completed', 47, 39),
    (226, 20, 29, '2026-01-10', 'Completed', 50, 44),
    (227, 20, 30, '2026-01-06', 'Completed', 44, 41),
    (228, 20, 31, '2026-01-09', 'Completed', 52, 52),
    (229, 20, 51, '2026-07-16', 'Dropped', 38, 15),
    (230, 20, 52, '2026-07-16', 'Dropped', 39, 16),
    (231, 20, 53, '2026-07-18', 'Dropped', 39, 16),
    (232, 20, 54, '2026-07-15', 'Dropped', 40, 16),
    (233, 21, 8, '2025-07-19', 'Completed', 50, 43),
    (234, 21, 9, '2025-07-15', 'Completed', 50, 44),
    (235, 21, 10, '2025-07-17', 'Completed', 51, 38),
    (236, 21, 11, '2025-07-17', 'Completed', 49, 43),
    (237, 21, 28, '2026-01-07', 'Completed', 47, 40),
    (238, 21, 29, '2026-01-10', 'Completed', 50, 42),
    (239, 21, 30, '2026-01-11', 'Completed', 44, 41),
    (240, 21, 31, '2026-01-07', 'Completed', 52, 45),
    (241, 21, 51, '2026-07-15', 'Enrolled', 38, 27),
    (242, 21, 52, '2026-07-19', 'Enrolled', 39, 30),
    (243, 21, 53, '2026-07-19', 'Enrolled', 39, 39),
    (244, 21, 54, '2026-07-14', 'Enrolled', 40, 30),
    (245, 22, 8, '2025-07-18', 'Completed', 50, 37),
    (246, 22, 9, '2025-07-20', 'Completed', 50, 50),
    (247, 22, 10, '2025-07-17', 'Completed', 51, 44),
    (248, 22, 11, '2025-07-16', 'Completed', 49, 42),
    (249, 22, 28, '2026-01-09', 'Completed', 47, 39),
    (250, 22, 29, '2026-01-09', 'Completed', 50, 42);
INSERT INTO enrollment (enrollment_id, student_id, offering_id, enrolled_on, status, classes_held, classes_attended) VALUES
    (251, 22, 30, '2026-01-06', 'Completed', 44, 44),
    (252, 22, 31, '2026-01-06', 'Completed', 52, 47),
    (253, 22, 51, '2026-07-15', 'Enrolled', 38, 36),
    (254, 22, 52, '2026-07-19', 'Enrolled', 39, 38),
    (255, 22, 53, '2026-07-18', 'Enrolled', 39, 39),
    (256, 22, 54, '2026-07-19', 'Enrolled', 40, 34),
    (257, 23, 8, '2025-07-19', 'Completed', 50, 35),
    (258, 23, 9, '2025-07-15', 'Completed', 50, 40),
    (259, 23, 10, '2025-07-19', 'Completed', 51, 45),
    (260, 23, 11, '2025-07-20', 'Completed', 49, 40),
    (261, 23, 28, '2026-01-11', 'Completed', 47, 36),
    (262, 23, 29, '2026-01-06', 'Completed', 50, 49),
    (263, 23, 30, '2026-01-11', 'Completed', 44, 34),
    (264, 23, 31, '2026-01-08', 'Completed', 52, 48),
    (265, 23, 51, '2026-07-14', 'Enrolled', 38, 34),
    (266, 23, 52, '2026-07-18', 'Enrolled', 39, 35),
    (267, 23, 53, '2026-07-15', 'Enrolled', 39, 32),
    (268, 23, 54, '2026-07-17', 'Enrolled', 40, 36),
    (269, 24, 8, '2025-07-19', 'Completed', 50, 46),
    (270, 24, 9, '2025-07-19', 'Completed', 50, 43),
    (271, 24, 10, '2025-07-20', 'Completed', 51, 49),
    (272, 24, 11, '2025-07-15', 'Completed', 49, 37),
    (273, 24, 28, '2026-01-11', 'Completed', 47, 37),
    (274, 24, 29, '2026-01-10', 'Completed', 50, 43),
    (275, 24, 30, '2026-01-07', 'Completed', 44, 38),
    (276, 24, 31, '2026-01-10', 'Completed', 52, 43),
    (277, 24, 51, '2026-07-17', 'Enrolled', 38, 31),
    (278, 24, 52, '2026-07-19', 'Enrolled', 39, 35),
    (279, 24, 53, '2026-07-14', 'Enrolled', 39, 39),
    (280, 24, 54, '2026-07-17', 'Enrolled', 40, 37),
    (281, 25, 12, '2025-07-20', 'Completed', 47, 45),
    (282, 25, 13, '2025-07-15', 'Completed', 48, 44),
    (283, 25, 7, '2025-07-17', 'Completed', 52, 43),
    (284, 25, 4, '2025-07-19', 'Completed', 47, 43),
    (285, 25, 32, '2026-01-11', 'Completed', 46, 40),
    (286, 25, 33, '2026-01-11', 'Completed', 48, 44),
    (287, 25, 34, '2026-01-11', 'Completed', 48, 37),
    (288, 25, 35, '2026-01-08', 'Completed', 49, 45),
    (289, 25, 55, '2026-07-18', 'Enrolled', 41, 35),
    (290, 25, 56, '2026-07-17', 'Enrolled', 40, 34),
    (291, 25, 57, '2026-07-18', 'Enrolled', 36, 32),
    (292, 25, 58, '2026-07-19', 'Enrolled', 41, 35),
    (293, 26, 12, '2025-07-20', 'Completed', 47, 36),
    (294, 26, 13, '2025-07-16', 'Completed', 48, 48),
    (295, 26, 7, '2025-07-18', 'Completed', 52, 49),
    (296, 26, 4, '2025-07-16', 'Completed', 47, 41),
    (297, 26, 32, '2026-01-11', 'Completed', 46, 34),
    (298, 26, 33, '2026-01-10', 'Completed', 48, 38),
    (299, 26, 34, '2026-01-10', 'Completed', 48, 43),
    (300, 26, 35, '2026-01-06', 'Completed', 49, 35),
    (301, 26, 55, '2026-07-15', 'Enrolled', 41, 37),
    (302, 26, 56, '2026-07-16', 'Enrolled', 40, 27),
    (303, 26, 57, '2026-07-14', 'Enrolled', 36, 30),
    (304, 26, 58, '2026-07-19', 'Enrolled', 41, 35),
    (305, 27, 12, '2025-07-18', 'Completed', 47, 35),
    (306, 27, 13, '2025-07-18', 'Completed', 48, 37),
    (307, 27, 7, '2025-07-18', 'Completed', 52, 48),
    (308, 27, 4, '2025-07-15', 'Completed', 47, 39),
    (309, 27, 32, '2026-01-09', 'Completed', 46, 44),
    (310, 27, 33, '2026-01-08', 'Completed', 48, 47),
    (311, 27, 34, '2026-01-11', 'Completed', 48, 48),
    (312, 27, 35, '2026-01-06', 'Completed', 49, 45),
    (313, 27, 55, '2026-07-17', 'Enrolled', 41, 40),
    (314, 27, 56, '2026-07-16', 'Enrolled', 40, 35),
    (315, 27, 57, '2026-07-17', 'Enrolled', 36, 34),
    (316, 27, 58, '2026-07-16', 'Enrolled', 41, 35),
    (317, 28, 12, '2025-07-19', 'Completed', 47, 40),
    (318, 28, 13, '2025-07-15', 'Completed', 48, 41),
    (319, 28, 7, '2025-07-20', 'Completed', 52, 47),
    (320, 28, 4, '2025-07-17', 'Completed', 47, 34),
    (321, 28, 32, '2026-01-11', 'Completed', 46, 41),
    (322, 28, 33, '2026-01-11', 'Completed', 48, 38),
    (323, 28, 34, '2026-01-08', 'Completed', 48, 45),
    (324, 28, 35, '2026-01-11', 'Completed', 49, 46),
    (325, 28, 55, '2026-07-19', 'Enrolled', 41, 33),
    (326, 28, 56, '2026-07-16', 'Enrolled', 40, 33),
    (327, 28, 57, '2026-07-16', 'Enrolled', 36, 30),
    (328, 28, 58, '2026-07-15', 'Enrolled', 41, 31),
    (329, 29, 12, '2025-07-19', 'Completed', 47, 39),
    (330, 29, 13, '2025-07-19', 'Completed', 48, 40),
    (331, 29, 7, '2025-07-18', 'Completed', 52, 48),
    (332, 29, 4, '2025-07-15', 'Completed', 47, 47),
    (333, 29, 32, '2026-01-07', 'Completed', 46, 46),
    (334, 29, 33, '2026-01-06', 'Completed', 48, 39),
    (335, 29, 34, '2026-01-11', 'Completed', 48, 39),
    (336, 29, 35, '2026-01-11', 'Completed', 49, 42),
    (337, 29, 55, '2026-07-15', 'Enrolled', 41, 37),
    (338, 29, 56, '2026-07-15', 'Enrolled', 40, 34),
    (339, 29, 57, '2026-07-16', 'Enrolled', 36, 31),
    (340, 29, 58, '2026-07-15', 'Enrolled', 41, 37),
    (341, 30, 12, '2025-07-15', 'Completed', 47, 44),
    (342, 30, 13, '2025-07-18', 'Completed', 48, 41),
    (343, 30, 7, '2025-07-17', 'Completed', 52, 45),
    (344, 30, 4, '2025-07-19', 'Completed', 47, 43),
    (345, 30, 32, '2026-01-10', 'Completed', 46, 43),
    (346, 30, 33, '2026-01-09', 'Completed', 48, 42),
    (347, 30, 34, '2026-01-09', 'Completed', 48, 48),
    (348, 30, 35, '2026-01-06', 'Completed', 49, 45),
    (349, 30, 55, '2026-07-15', 'Enrolled', 41, 34),
    (350, 30, 56, '2026-07-15', 'Enrolled', 40, 36),
    (351, 30, 57, '2026-07-18', 'Enrolled', 36, 26),
    (352, 30, 58, '2026-07-18', 'Enrolled', 41, 33),
    (353, 31, 14, '2025-07-15', 'Completed', 51, 50),
    (354, 31, 15, '2025-07-16', 'Completed', 52, 47),
    (355, 31, 16, '2025-07-16', 'Completed', 51, 42),
    (356, 31, 17, '2025-07-19', 'Completed', 45, 44),
    (357, 31, 36, '2026-01-06', 'Completed', 50, 45),
    (358, 31, 37, '2026-01-10', 'Completed', 44, 39),
    (359, 31, 38, '2026-01-11', 'Completed', 51, 40),
    (360, 31, 39, '2026-01-08', 'Completed', 52, 45),
    (361, 31, 59, '2026-07-16', 'Enrolled', 41, 32),
    (362, 31, 60, '2026-07-14', 'Enrolled', 40, 34),
    (363, 31, 61, '2026-07-18', 'Enrolled', 38, 31),
    (364, 31, 62, '2026-07-16', 'Enrolled', 42, 38),
    (365, 32, 14, '2025-07-17', 'Completed', 51, 45),
    (366, 32, 15, '2025-07-20', 'Completed', 52, 43),
    (367, 32, 16, '2025-07-18', 'Completed', 51, 42),
    (368, 32, 17, '2025-07-16', 'Completed', 45, 42),
    (369, 32, 36, '2026-01-06', 'Completed', 50, 41),
    (370, 32, 37, '2026-01-08', 'Completed', 44, 37),
    (371, 32, 38, '2026-01-07', 'Completed', 51, 40),
    (372, 32, 39, '2026-01-10', 'Completed', 52, 45),
    (373, 32, 59, '2026-07-17', 'Enrolled', 41, 36),
    (374, 32, 60, '2026-07-14', 'Enrolled', 40, 31),
    (375, 32, 61, '2026-07-18', 'Enrolled', 38, 37),
    (376, 32, 62, '2026-07-16', 'Enrolled', 42, 37),
    (377, 33, 14, '2025-07-16', 'Completed', 51, 35),
    (378, 33, 15, '2025-07-15', 'Completed', 52, 50),
    (379, 33, 16, '2025-07-20', 'Completed', 51, 44),
    (380, 33, 17, '2025-07-18', 'Completed', 45, 42),
    (381, 33, 36, '2026-01-11', 'Completed', 50, 46),
    (382, 33, 37, '2026-01-08', 'Completed', 44, 44),
    (383, 33, 38, '2026-01-11', 'Completed', 51, 40),
    (384, 33, 39, '2026-01-09', 'Completed', 52, 46),
    (385, 33, 59, '2026-07-18', 'Enrolled', 41, 38),
    (386, 33, 60, '2026-07-14', 'Enrolled', 40, 31),
    (387, 33, 61, '2026-07-15', 'Enrolled', 38, 35),
    (388, 33, 62, '2026-07-15', 'Enrolled', 42, 33),
    (389, 34, 14, '2025-07-18', 'Completed', 51, 47),
    (390, 34, 15, '2025-07-20', 'Completed', 52, 43),
    (391, 34, 16, '2025-07-15', 'Completed', 51, 41),
    (392, 34, 17, '2025-07-17', 'Completed', 45, 42),
    (393, 34, 36, '2026-01-09', 'Completed', 50, 47),
    (394, 34, 37, '2026-01-09', 'Completed', 44, 41),
    (395, 34, 38, '2026-01-07', 'Completed', 51, 42),
    (396, 34, 39, '2026-01-09', 'Completed', 52, 45),
    (397, 34, 59, '2026-07-18', 'Enrolled', 41, 40),
    (398, 34, 60, '2026-07-17', 'Enrolled', 40, 32),
    (399, 34, 61, '2026-07-16', 'Enrolled', 38, 34),
    (400, 34, 62, '2026-07-19', 'Enrolled', 42, 39),
    (401, 35, 14, '2025-07-17', 'Completed', 51, 51),
    (402, 35, 15, '2025-07-15', 'Completed', 52, 42),
    (403, 35, 16, '2025-07-20', 'Completed', 51, 39),
    (404, 35, 17, '2025-07-19', 'Completed', 45, 42),
    (405, 35, 36, '2026-01-06', 'Completed', 50, 39),
    (406, 35, 37, '2026-01-11', 'Completed', 44, 40),
    (407, 35, 38, '2026-01-06', 'Completed', 51, 47),
    (408, 35, 39, '2026-01-08', 'Completed', 52, 45),
    (409, 35, 59, '2026-07-14', 'Enrolled', 41, 38),
    (410, 35, 60, '2026-07-16', 'Enrolled', 40, 32),
    (411, 35, 61, '2026-07-19', 'Enrolled', 38, 32),
    (412, 35, 62, '2026-07-17', 'Enrolled', 42, 35),
    (413, 36, 14, '2025-07-18', 'Completed', 51, 43),
    (414, 36, 15, '2025-07-20', 'Completed', 52, 47),
    (415, 36, 16, '2025-07-17', 'Completed', 51, 47),
    (416, 36, 17, '2025-07-19', 'Completed', 45, 37),
    (417, 36, 36, '2026-01-09', 'Completed', 50, 46),
    (418, 36, 37, '2026-01-11', 'Completed', 44, 36),
    (419, 36, 38, '2026-01-08', 'Completed', 51, 47),
    (420, 36, 39, '2026-01-10', 'Completed', 52, 43),
    (421, 36, 59, '2026-07-18', 'Enrolled', 41, 33),
    (422, 36, 60, '2026-07-18', 'Enrolled', 40, 36),
    (423, 36, 61, '2026-07-19', 'Enrolled', 38, 38),
    (424, 36, 62, '2026-07-18', 'Enrolled', 42, 36),
    (425, 37, 63, '2026-07-17', 'Enrolled', 38, 30),
    (426, 37, 64, '2026-07-18', 'Enrolled', 41, 35),
    (427, 37, 65, '2026-07-15', 'Enrolled', 36, 30),
    (428, 37, 66, '2026-07-19', 'Enrolled', 39, 31),
    (429, 38, 63, '2026-07-14', 'Enrolled', 38, 34),
    (430, 38, 64, '2026-07-16', 'Enrolled', 41, 31),
    (431, 38, 65, '2026-07-16', 'Enrolled', 36, 31),
    (432, 38, 66, '2026-07-15', 'Enrolled', 39, 28),
    (433, 39, 63, '2026-07-15', 'Enrolled', 38, 36),
    (434, 39, 64, '2026-07-15', 'Enrolled', 41, 37),
    (435, 39, 65, '2026-07-15', 'Enrolled', 36, 29),
    (436, 39, 66, '2026-07-15', 'Enrolled', 39, 34),
    (437, 40, 63, '2026-07-19', 'Enrolled', 38, 38),
    (438, 40, 64, '2026-07-16', 'Enrolled', 41, 34),
    (439, 40, 65, '2026-07-14', 'Enrolled', 36, 28),
    (440, 40, 66, '2026-07-17', 'Enrolled', 39, 31),
    (441, 41, 63, '2026-07-16', 'Enrolled', 38, 32),
    (442, 41, 64, '2026-07-19', 'Enrolled', 41, 38),
    (443, 41, 65, '2026-07-17', 'Enrolled', 36, 31),
    (444, 41, 66, '2026-07-14', 'Enrolled', 39, 31),
    (445, 42, 63, '2026-07-14', 'Enrolled', 38, 26),
    (446, 42, 64, '2026-07-14', 'Enrolled', 41, 34),
    (447, 42, 65, '2026-07-14', 'Enrolled', 36, 29),
    (448, 42, 66, '2026-07-14', 'Enrolled', 39, 27),
    (449, 43, 63, '2026-07-15', 'Enrolled', 38, 30),
    (450, 43, 64, '2026-07-15', 'Enrolled', 41, 32),
    (451, 43, 65, '2026-07-18', 'Enrolled', 36, 30),
    (452, 43, 66, '2026-07-19', 'Enrolled', 39, 30),
    (453, 44, 63, '2026-07-17', 'Enrolled', 38, 31),
    (454, 44, 64, '2026-07-15', 'Enrolled', 41, 37),
    (455, 44, 65, '2026-07-17', 'Enrolled', 36, 28),
    (456, 44, 66, '2026-07-15', 'Enrolled', 39, 35),
    (457, 45, 63, '2026-07-14', 'Enrolled', 38, 34),
    (458, 45, 64, '2026-07-17', 'Enrolled', 41, 34),
    (459, 45, 65, '2026-07-19', 'Enrolled', 36, 33),
    (460, 45, 66, '2026-07-19', 'Enrolled', 39, 34),
    (461, 46, 63, '2026-07-18', 'Enrolled', 38, 30),
    (462, 46, 64, '2026-07-15', 'Enrolled', 41, 34),
    (463, 46, 65, '2026-07-16', 'Enrolled', 36, 36),
    (464, 46, 66, '2026-07-17', 'Enrolled', 39, 35),
    (465, 47, 63, '2026-07-16', 'Enrolled', 38, 36),
    (466, 47, 64, '2026-07-16', 'Enrolled', 41, 36),
    (467, 47, 65, '2026-07-17', 'Enrolled', 36, 23),
    (468, 47, 66, '2026-07-14', 'Enrolled', 39, 35),
    (469, 48, 63, '2026-07-19', 'Enrolled', 38, 32),
    (470, 48, 64, '2026-07-19', 'Enrolled', 41, 39),
    (471, 48, 65, '2026-07-16', 'Enrolled', 36, 36),
    (472, 48, 66, '2026-07-15', 'Enrolled', 39, 38),
    (473, 49, 67, '2026-07-15', 'Enrolled', 39, 35),
    (474, 49, 68, '2026-07-18', 'Enrolled', 38, 31),
    (475, 49, 69, '2026-07-18', 'Enrolled', 40, 34),
    (476, 49, 66, '2026-07-18', 'Enrolled', 39, 22),
    (477, 50, 67, '2026-07-17', 'Enrolled', 39, 26),
    (478, 50, 68, '2026-07-17', 'Enrolled', 38, 35),
    (479, 50, 69, '2026-07-17', 'Enrolled', 40, 35),
    (480, 50, 66, '2026-07-18', 'Enrolled', 39, 25),
    (481, 51, 67, '2026-07-17', 'Enrolled', 39, 33),
    (482, 51, 68, '2026-07-15', 'Enrolled', 38, 34),
    (483, 51, 69, '2026-07-16', 'Enrolled', 40, 36),
    (484, 51, 66, '2026-07-18', 'Enrolled', 39, 38),
    (485, 52, 67, '2026-07-14', 'Enrolled', 39, 31),
    (486, 52, 68, '2026-07-17', 'Enrolled', 38, 35),
    (487, 52, 69, '2026-07-16', 'Enrolled', 40, 32),
    (488, 52, 66, '2026-07-18', 'Enrolled', 39, 34),
    (489, 53, 67, '2026-07-17', 'Enrolled', 39, 34),
    (490, 53, 68, '2026-07-17', 'Enrolled', 38, 34),
    (491, 53, 69, '2026-07-15', 'Enrolled', 40, 40),
    (492, 53, 66, '2026-07-16', 'Enrolled', 39, 39),
    (493, 54, 67, '2026-07-14', 'Enrolled', 39, 31),
    (494, 54, 68, '2026-07-16', 'Enrolled', 38, 33),
    (495, 54, 69, '2026-07-19', 'Enrolled', 40, 34),
    (496, 54, 66, '2026-07-17', 'Enrolled', 39, 39),
    (497, 55, 70, '2026-07-16', 'Enrolled', 42, 36),
    (498, 55, 71, '2026-07-17', 'Enrolled', 42, 37),
    (499, 55, 72, '2026-07-18', 'Enrolled', 40, 35),
    (500, 55, 73, '2026-07-19', 'Enrolled', 42, 38);
INSERT INTO enrollment (enrollment_id, student_id, offering_id, enrolled_on, status, classes_held, classes_attended) VALUES
    (501, 56, 70, '2026-07-18', 'Enrolled', 42, 42),
    (502, 56, 71, '2026-07-17', 'Enrolled', 42, 34),
    (503, 56, 72, '2026-07-15', 'Enrolled', 40, 29),
    (504, 56, 73, '2026-07-18', 'Enrolled', 42, 33),
    (505, 57, 70, '2026-07-17', 'Enrolled', 42, 37),
    (506, 57, 71, '2026-07-14', 'Enrolled', 42, 35),
    (507, 57, 72, '2026-07-16', 'Enrolled', 40, 32),
    (508, 57, 73, '2026-07-17', 'Enrolled', 42, 34),
    (509, 58, 70, '2026-07-19', 'Enrolled', 42, 41),
    (510, 58, 71, '2026-07-17', 'Enrolled', 42, 31),
    (511, 58, 72, '2026-07-18', 'Enrolled', 40, 37),
    (512, 58, 73, '2026-07-14', 'Enrolled', 42, 35),
    (513, 59, 70, '2026-07-17', 'Enrolled', 42, 27),
    (514, 59, 71, '2026-07-14', 'Enrolled', 42, 38),
    (515, 59, 72, '2026-07-14', 'Enrolled', 40, 35),
    (516, 59, 73, '2026-07-14', 'Enrolled', 42, 36),
    (517, 60, 70, '2026-07-17', 'Enrolled', 42, 36),
    (518, 60, 71, '2026-07-19', 'Enrolled', 42, 38),
    (519, 60, 72, '2026-07-14', 'Enrolled', 40, 39),
    (520, 60, 73, '2026-07-16', 'Enrolled', 42, 39),
    (521, 61, 74, '2026-07-15', 'Enrolled', 40, 37),
    (522, 61, 75, '2026-07-17', 'Enrolled', 36, 36),
    (523, 61, 69, '2026-07-14', 'Enrolled', 40, 31),
    (524, 61, 66, '2026-07-15', 'Enrolled', 39, 33),
    (525, 62, 74, '2026-07-19', 'Enrolled', 40, 36),
    (526, 62, 75, '2026-07-19', 'Enrolled', 36, 30),
    (527, 62, 69, '2026-07-15', 'Enrolled', 40, 37),
    (528, 62, 66, '2026-07-16', 'Enrolled', 39, 33),
    (529, 63, 74, '2026-07-16', 'Enrolled', 40, 32),
    (530, 63, 75, '2026-07-19', 'Enrolled', 36, 34),
    (531, 63, 69, '2026-07-14', 'Enrolled', 40, 34),
    (532, 63, 66, '2026-07-15', 'Enrolled', 39, 35),
    (533, 64, 74, '2026-07-14', 'Enrolled', 40, 35),
    (534, 64, 75, '2026-07-19', 'Enrolled', 36, 31),
    (535, 64, 69, '2026-07-16', 'Enrolled', 40, 32),
    (536, 64, 66, '2026-07-17', 'Enrolled', 39, 34),
    (537, 65, 74, '2026-07-16', 'Enrolled', 40, 40),
    (538, 65, 75, '2026-07-18', 'Enrolled', 36, 26),
    (539, 65, 69, '2026-07-17', 'Enrolled', 40, 34),
    (540, 65, 66, '2026-07-15', 'Enrolled', 39, 32),
    (541, 66, 74, '2026-07-19', 'Enrolled', 40, 27),
    (542, 66, 75, '2026-07-18', 'Enrolled', 36, 29),
    (543, 66, 69, '2026-07-17', 'Enrolled', 40, 37),
    (544, 66, 66, '2026-07-15', 'Enrolled', 39, 38),
    (545, 67, 76, '2026-07-15', 'Enrolled', 42, 37),
    (546, 67, 77, '2026-07-18', 'Enrolled', 38, 29),
    (547, 67, 78, '2026-07-17', 'Enrolled', 38, 33),
    (548, 67, 79, '2026-07-18', 'Enrolled', 36, 34),
    (549, 68, 76, '2026-07-15', 'Enrolled', 42, 42),
    (550, 68, 77, '2026-07-14', 'Enrolled', 38, 33),
    (551, 68, 78, '2026-07-19', 'Enrolled', 38, 34),
    (552, 68, 79, '2026-07-15', 'Enrolled', 36, 27),
    (553, 69, 76, '2026-07-17', 'Enrolled', 42, 40),
    (554, 69, 77, '2026-07-17', 'Enrolled', 38, 37),
    (555, 69, 78, '2026-07-15', 'Enrolled', 38, 33),
    (556, 69, 79, '2026-07-18', 'Enrolled', 36, 34),
    (557, 70, 76, '2026-07-17', 'Enrolled', 42, 37),
    (558, 70, 77, '2026-07-17', 'Enrolled', 38, 30),
    (559, 70, 78, '2026-07-15', 'Enrolled', 38, 32),
    (560, 70, 79, '2026-07-17', 'Enrolled', 36, 30),
    (561, 71, 76, '2026-07-17', 'Enrolled', 42, 41),
    (562, 71, 77, '2026-07-15', 'Enrolled', 38, 29),
    (563, 71, 78, '2026-07-18', 'Enrolled', 38, 29),
    (564, 71, 79, '2026-07-15', 'Enrolled', 36, 27),
    (565, 72, 76, '2026-07-19', 'Enrolled', 42, 42),
    (566, 72, 77, '2026-07-16', 'Enrolled', 38, 28),
    (567, 72, 78, '2026-07-14', 'Enrolled', 38, 37),
    (568, 72, 79, '2026-07-16', 'Enrolled', 36, 32);

-- Exam marks for the two finished semesters (grades are filled in by a trigger) (284 rows)
INSERT INTO exam_result (enrollment_id, internal_marks, external_marks, result_date) VALUES
    (1, 30, 45, '2026-01-20'),
    (2, 31, 35, '2026-01-20'),
    (3, 29, 47, '2026-01-20'),
    (4, 33, 45, '2026-01-20'),
    (5, 35, 54, '2026-07-02'),
    (6, 30, 35, '2026-07-02'),
    (7, 24, 31, '2026-07-02'),
    (8, 30, 47, '2026-07-02'),
    (13, 24, 31, '2026-01-20'),
    (14, 19, 28, '2026-01-20'),
    (15, 22, 33, '2026-01-20'),
    (16, 20, 34, '2026-01-20'),
    (17, 26, 32, '2026-07-02'),
    (18, 24, 35, '2026-07-02'),
    (19, 20, 27, '2026-07-02'),
    (20, 24, 24, '2026-07-02'),
    (25, 27, 40, '2026-01-20'),
    (26, 23, 25, '2026-01-20'),
    (27, 23, 29, '2026-01-20'),
    (28, 18, 24, '2026-01-20'),
    (29, 31, 35, '2026-01-20'),
    (30, 31, 44, '2026-01-20'),
    (31, 32, 42, '2026-01-20'),
    (32, 35, 51, '2026-01-20'),
    (33, 30, 38, '2026-07-02'),
    (34, 29, 38, '2026-07-02'),
    (35, 32, 47, '2026-07-02'),
    (36, 28, 39, '2026-07-02'),
    (41, 27, 42, '2026-01-20'),
    (42, 29, 34, '2026-01-20'),
    (43, 23, 34, '2026-01-20'),
    (44, 25, 32, '2026-01-20'),
    (45, 26, 30, '2026-07-02'),
    (46, 23, 37, '2026-07-02'),
    (47, 28, 36, '2026-07-02'),
    (48, 31, 35, '2026-07-02'),
    (53, 28, 35, '2026-01-20'),
    (54, 29, 36, '2026-01-20'),
    (55, 27, 37, '2026-01-20'),
    (56, 27, 36, '2026-01-20'),
    (57, 29, 38, '2026-07-02'),
    (58, 27, 32, '2026-07-02'),
    (59, 30, 39, '2026-07-02'),
    (60, 32, 42, '2026-07-02'),
    (65, 25, 32, '2026-01-20'),
    (66, 32, 42, '2026-01-20'),
    (67, 28, 41, '2026-01-20'),
    (68, 30, 37, '2026-01-20'),
    (69, 31, 38, '2026-07-02'),
    (70, 32, 41, '2026-07-02'),
    (71, 31, 42, '2026-07-02'),
    (72, 29, 31, '2026-07-02'),
    (77, 15, 23, '2026-01-20'),
    (78, 14, 13, '2026-01-20'),
    (79, 23, 37, '2026-01-20'),
    (80, 18, 28, '2026-01-20'),
    (81, 18, 22, '2026-07-02'),
    (82, 16, 22, '2026-07-02'),
    (83, 15, 13, '2026-07-02'),
    (84, 19, 23, '2026-07-02'),
    (89, 31, 44, '2026-01-20'),
    (90, 33, 49, '2026-01-20'),
    (91, 24, 33, '2026-01-20'),
    (92, 31, 41, '2026-01-20'),
    (93, 31, 38, '2026-07-02'),
    (94, 34, 51, '2026-07-02'),
    (95, 28, 35, '2026-07-02'),
    (96, 29, 41, '2026-07-02'),
    (101, 23, 28, '2026-01-20'),
    (102, 22, 29, '2026-01-20'),
    (103, 23, 36, '2026-01-20'),
    (104, 23, 31, '2026-01-20'),
    (105, 22, 23, '2026-07-02'),
    (106, 23, 26, '2026-07-02'),
    (107, 24, 26, '2026-07-02'),
    (108, 23, 26, '2026-07-02'),
    (113, 19, 20, '2026-01-20'),
    (114, 15, 22, '2026-01-20'),
    (115, 24, 29, '2026-01-20'),
    (116, 19, 27, '2026-01-20'),
    (117, 22, 33, '2026-07-02'),
    (118, 18, 16, '2026-07-02'),
    (119, 19, 21, '2026-07-02'),
    (120, 16, 16, '2026-07-02'),
    (125, 30, 39, '2026-01-20'),
    (126, 33, 45, '2026-01-20'),
    (127, 30, 38, '2026-01-20'),
    (128, 32, 46, '2026-01-20'),
    (129, 33, 44, '2026-07-02'),
    (130, 32, 44, '2026-07-02'),
    (131, 24, 29, '2026-07-02'),
    (132, 26, 33, '2026-07-02'),
    (137, 22, 26, '2026-01-20'),
    (138, 21, 20, '2026-01-20'),
    (139, 20, 17, '2026-01-20'),
    (140, 22, 29, '2026-01-20'),
    (141, 24, 33, '2026-07-02'),
    (142, 28, 42, '2026-07-02'),
    (143, 23, 26, '2026-07-02'),
    (144, 22, 26, '2026-07-02'),
    (149, 15, 20, '2026-01-20'),
    (150, 22, 30, '2026-01-20'),
    (151, 23, 29, '2026-01-20'),
    (152, 20, 29, '2026-01-20'),
    (153, 21, 28, '2026-07-02'),
    (154, 17, 21, '2026-07-02'),
    (155, 18, 23, '2026-07-02'),
    (156, 16, 23, '2026-07-02'),
    (161, 34, 51, '2026-01-20'),
    (162, 35, 44, '2026-01-20'),
    (163, 33, 44, '2026-01-20'),
    (164, 38, 54, '2026-01-20'),
    (165, 40, 58, '2026-07-02'),
    (166, 40, 60, '2026-07-02'),
    (167, 35, 47, '2026-07-02'),
    (168, 32, 36, '2026-07-02'),
    (173, 26, 30, '2026-01-20'),
    (174, 31, 44, '2026-01-20'),
    (175, 25, 28, '2026-01-20'),
    (176, 23, 23, '2026-01-20'),
    (177, 33, 42, '2026-07-02'),
    (178, 22, 26, '2026-07-02'),
    (179, 22, 20, '2026-07-02'),
    (180, 26, 33, '2026-07-02'),
    (185, 29, 37, '2026-01-20'),
    (186, 23, 31, '2026-01-20'),
    (187, 30, 38, '2026-01-20'),
    (188, 28, 39, '2026-01-20'),
    (189, 26, 32, '2026-07-02'),
    (190, 26, 35, '2026-07-02'),
    (191, 29, 33, '2026-07-02'),
    (192, 28, 27, '2026-07-02'),
    (197, 25, 35, '2026-01-20'),
    (198, 24, 28, '2026-01-20'),
    (199, 27, 39, '2026-01-20'),
    (200, 26, 32, '2026-01-20'),
    (201, 25, 29, '2026-07-02'),
    (202, 27, 33, '2026-07-02'),
    (203, 21, 26, '2026-07-02'),
    (204, 30, 42, '2026-07-02'),
    (209, 23, 27, '2026-01-20'),
    (210, 22, 39, '2026-01-20'),
    (211, 14, 16, '2026-01-20'),
    (212, 22, 29, '2026-01-20'),
    (213, 22, 29, '2026-07-02'),
    (214, 22, 28, '2026-07-02'),
    (215, 18, 18, '2026-07-02'),
    (216, 24, 31, '2026-07-02'),
    (221, 37, 49, '2026-01-20'),
    (222, 32, 43, '2026-01-20'),
    (223, 37, 58, '2026-01-20'),
    (224, 39, 47, '2026-01-20'),
    (225, 37, 54, '2026-07-02'),
    (226, 29, 38, '2026-07-02'),
    (227, 36, 52, '2026-07-02'),
    (228, 36, 52, '2026-07-02'),
    (233, 25, 32, '2026-01-20'),
    (234, 26, 35, '2026-01-20'),
    (235, 21, 31, '2026-01-20'),
    (236, 23, 28, '2026-01-20'),
    (237, 23, 30, '2026-07-02'),
    (238, 25, 33, '2026-07-02'),
    (239, 27, 33, '2026-07-02'),
    (240, 25, 32, '2026-07-02'),
    (245, 27, 36, '2026-01-20'),
    (246, 18, 27, '2026-01-20'),
    (247, 27, 28, '2026-01-20'),
    (248, 28, 44, '2026-01-20'),
    (249, 27, 34, '2026-07-02'),
    (250, 29, 44, '2026-07-02'),
    (251, 19, 25, '2026-07-02'),
    (252, 27, 36, '2026-07-02'),
    (257, 25, 32, '2026-01-20'),
    (258, 29, 44, '2026-01-20'),
    (259, 27, 42, '2026-01-20'),
    (260, 27, 30, '2026-01-20'),
    (261, 24, 25, '2026-07-02'),
    (262, 32, 51, '2026-07-02'),
    (263, 24, 31, '2026-07-02'),
    (264, 27, 35, '2026-07-02'),
    (269, 24, 35, '2026-01-20'),
    (270, 28, 35, '2026-01-20'),
    (271, 26, 32, '2026-01-20'),
    (272, 26, 36, '2026-01-20'),
    (273, 25, 32, '2026-07-02'),
    (274, 26, 38, '2026-07-02'),
    (275, 22, 30, '2026-07-02'),
    (276, 27, 38, '2026-07-02'),
    (281, 40, 49, '2026-01-20'),
    (282, 37, 51, '2026-01-20'),
    (283, 32, 49, '2026-01-20'),
    (284, 38, 45, '2026-01-20'),
    (285, 40, 54, '2026-07-02'),
    (286, 35, 45, '2026-07-02'),
    (287, 40, 54, '2026-07-02'),
    (288, 40, 56, '2026-07-02'),
    (293, 32, 41, '2026-01-20'),
    (294, 25, 27, '2026-01-20'),
    (295, 21, 27, '2026-01-20'),
    (296, 30, 42, '2026-01-20'),
    (297, 28, 39, '2026-07-02'),
    (298, 28, 28, '2026-07-02'),
    (299, 30, 37, '2026-07-02'),
    (300, 28, 34, '2026-07-02'),
    (305, 26, 36, '2026-01-20'),
    (306, 20, 28, '2026-01-20'),
    (307, 23, 31, '2026-01-20'),
    (308, 24, 37, '2026-01-20'),
    (309, 16, 19, '2026-07-02'),
    (310, 19, 26, '2026-07-02'),
    (311, 21, 27, '2026-07-02'),
    (312, 23, 31, '2026-07-02'),
    (317, 35, 39, '2026-01-20'),
    (318, 31, 40, '2026-01-20'),
    (319, 31, 35, '2026-01-20'),
    (320, 33, 48, '2026-01-20'),
    (321, 31, 45, '2026-07-02'),
    (322, 32, 48, '2026-07-02'),
    (323, 28, 32, '2026-07-02'),
    (324, 31, 42, '2026-07-02'),
    (329, 22, 26, '2026-01-20'),
    (330, 26, 36, '2026-01-20'),
    (331, 20, 26, '2026-01-20'),
    (332, 21, 26, '2026-01-20'),
    (333, 23, 25, '2026-07-02'),
    (334, 24, 32, '2026-07-02'),
    (335, 22, 29, '2026-07-02'),
    (336, 19, 18, '2026-07-02'),
    (341, 29, 41, '2026-01-20'),
    (342, 27, 43, '2026-01-20'),
    (343, 23, 30, '2026-01-20'),
    (344, 29, 43, '2026-01-20'),
    (345, 24, 32, '2026-07-02'),
    (346, 27, 33, '2026-07-02'),
    (347, 25, 26, '2026-07-02'),
    (348, 24, 33, '2026-07-02'),
    (353, 40, 54, '2026-01-20'),
    (354, 40, 60, '2026-01-20'),
    (355, 40, 57, '2026-01-20'),
    (356, 40, 55, '2026-01-20'),
    (357, 39, 60, '2026-07-02'),
    (358, 36, 45, '2026-07-02'),
    (359, 40, 56, '2026-07-02'),
    (360, 40, 58, '2026-07-02'),
    (365, 33, 46, '2026-01-20'),
    (366, 34, 46, '2026-01-20'),
    (367, 37, 44, '2026-01-20'),
    (368, 31, 43, '2026-01-20'),
    (369, 31, 42, '2026-07-02'),
    (370, 30, 36, '2026-07-02');
INSERT INTO exam_result (enrollment_id, internal_marks, external_marks, result_date) VALUES
    (371, 39, 53, '2026-07-02'),
    (372, 33, 44, '2026-07-02'),
    (377, 38, 50, '2026-01-20'),
    (378, 40, 55, '2026-01-20'),
    (379, 38, 58, '2026-01-20'),
    (380, 37, 41, '2026-01-20'),
    (381, 38, 43, '2026-07-02'),
    (382, 36, 54, '2026-07-02'),
    (383, 36, 51, '2026-07-02'),
    (384, 34, 44, '2026-07-02'),
    (389, 24, 27, '2026-01-20'),
    (390, 28, 35, '2026-01-20'),
    (391, 28, 33, '2026-01-20'),
    (392, 23, 26, '2026-01-20'),
    (393, 30, 42, '2026-07-02'),
    (394, 30, 38, '2026-07-02'),
    (395, 30, 33, '2026-07-02'),
    (396, 24, 37, '2026-07-02'),
    (401, 33, 44, '2026-01-20'),
    (402, 32, 45, '2026-01-20'),
    (403, 37, 45, '2026-01-20'),
    (404, 31, 43, '2026-01-20'),
    (405, 30, 40, '2026-07-02'),
    (406, 26, 37, '2026-07-02'),
    (407, 34, 50, '2026-07-02'),
    (408, 31, 43, '2026-07-02'),
    (413, 21, 31, '2026-01-20'),
    (414, 29, 36, '2026-01-20'),
    (415, 27, 33, '2026-01-20'),
    (416, 29, 40, '2026-01-20'),
    (417, 23, 36, '2026-07-02'),
    (418, 22, 28, '2026-07-02'),
    (419, 26, 25, '2026-07-02'),
    (420, 29, 38, '2026-07-02');

-- Hostels (3 rows)
INSERT INTO hostel (hostel_id, hostel_name, hostel_type, capacity, fee_per_semester) VALUES
    (1, 'Aryabhata Boys Hostel', 'Boys', 200, 45000.00),
    (2, 'Kalpana Chawla Girls Hostel', 'Girls', 150, 48000.00),
    (3, 'C.V. Raman Boys Hostel', 'Boys', 120, 40000.00);

-- Hostel allotments (82 rows)
INSERT INTO hostel_allotment (allotment_id, student_id, hostel_id, term_id, room_no, allotted_on) VALUES
    (1, 1, 2, 1, 'G119', '2025-07-18'),
    (2, 2, 1, 1, 'B326', '2025-07-18'),
    (3, 3, 2, 1, 'G306', '2025-07-18'),
    (4, 5, 2, 1, 'G216', '2025-07-18'),
    (5, 6, 1, 1, 'B223', '2025-07-18'),
    (6, 9, 3, 1, 'B115', '2025-07-18'),
    (7, 12, 1, 1, 'B124', '2025-07-18'),
    (8, 13, 1, 1, 'B316', '2025-07-18'),
    (9, 16, 1, 1, 'B101', '2025-07-18'),
    (10, 18, 2, 1, 'G301', '2025-07-18'),
    (11, 20, 2, 1, 'G302', '2025-07-18'),
    (12, 21, 2, 1, 'G313', '2025-07-18'),
    (13, 22, 2, 1, 'G115', '2025-07-18'),
    (14, 23, 3, 1, 'B208', '2025-07-18'),
    (15, 24, 3, 1, 'B114', '2025-07-18'),
    (16, 26, 2, 1, 'G227', '2025-07-18'),
    (17, 27, 2, 1, 'G211', '2025-07-18'),
    (18, 28, 1, 1, 'B116', '2025-07-18'),
    (19, 29, 3, 1, 'B208', '2025-07-18'),
    (20, 33, 2, 1, 'G221', '2025-07-18'),
    (21, 1, 2, 2, 'G119', '2026-01-09'),
    (22, 2, 1, 2, 'B326', '2026-01-09'),
    (23, 5, 2, 2, 'G216', '2026-01-09'),
    (24, 6, 1, 2, 'B223', '2026-01-09'),
    (25, 9, 3, 2, 'B115', '2026-01-09'),
    (26, 12, 1, 2, 'B124', '2026-01-09'),
    (27, 13, 1, 2, 'B316', '2026-01-09'),
    (28, 16, 1, 2, 'B101', '2026-01-09'),
    (29, 18, 2, 2, 'G301', '2026-01-09'),
    (30, 20, 2, 2, 'G302', '2026-01-09'),
    (31, 21, 2, 2, 'G313', '2026-01-09'),
    (32, 22, 2, 2, 'G115', '2026-01-09'),
    (33, 23, 3, 2, 'B208', '2026-01-09'),
    (34, 24, 3, 2, 'B114', '2026-01-09'),
    (35, 26, 2, 2, 'G227', '2026-01-09'),
    (36, 27, 2, 2, 'G211', '2026-01-09'),
    (37, 28, 1, 2, 'B116', '2026-01-09'),
    (38, 29, 3, 2, 'B208', '2026-01-09'),
    (39, 33, 2, 2, 'G221', '2026-01-09'),
    (40, 1, 2, 3, 'G119', '2026-07-17'),
    (41, 2, 1, 3, 'B326', '2026-07-17'),
    (42, 5, 2, 3, 'G216', '2026-07-17'),
    (43, 6, 1, 3, 'B223', '2026-07-17'),
    (44, 9, 3, 3, 'B115', '2026-07-17'),
    (45, 12, 1, 3, 'B124', '2026-07-17'),
    (46, 13, 1, 3, 'B316', '2026-07-17'),
    (47, 16, 1, 3, 'B101', '2026-07-17'),
    (48, 18, 2, 3, 'G301', '2026-07-17'),
    (49, 20, 2, 3, 'G302', '2026-07-17'),
    (50, 21, 2, 3, 'G313', '2026-07-17'),
    (51, 22, 2, 3, 'G115', '2026-07-17'),
    (52, 23, 3, 3, 'B208', '2026-07-17'),
    (53, 24, 3, 3, 'B114', '2026-07-17'),
    (54, 26, 2, 3, 'G227', '2026-07-17'),
    (55, 27, 2, 3, 'G211', '2026-07-17'),
    (56, 28, 1, 3, 'B116', '2026-07-17'),
    (57, 29, 3, 3, 'B208', '2026-07-17'),
    (58, 33, 2, 3, 'G221', '2026-07-17'),
    (59, 38, 1, 3, 'B325', '2026-07-17'),
    (60, 39, 3, 3, 'B109', '2026-07-17'),
    (61, 40, 3, 3, 'B104', '2026-07-17'),
    (62, 45, 2, 3, 'G110', '2026-07-17'),
    (63, 46, 2, 3, 'G323', '2026-07-17'),
    (64, 47, 2, 3, 'G116', '2026-07-17'),
    (65, 48, 3, 3, 'B113', '2026-07-17'),
    (66, 49, 1, 3, 'B109', '2026-07-17'),
    (67, 51, 3, 3, 'B322', '2026-07-17'),
    (68, 52, 1, 3, 'B106', '2026-07-17'),
    (69, 53, 2, 3, 'G204', '2026-07-17'),
    (70, 54, 1, 3, 'B205', '2026-07-17'),
    (71, 56, 2, 3, 'G113', '2026-07-17'),
    (72, 57, 2, 3, 'G311', '2026-07-17'),
    (73, 60, 2, 3, 'G213', '2026-07-17'),
    (74, 61, 2, 3, 'G224', '2026-07-17'),
    (75, 62, 3, 3, 'B222', '2026-07-17'),
    (76, 65, 3, 3, 'B114', '2026-07-17'),
    (77, 66, 1, 3, 'B112', '2026-07-17'),
    (78, 67, 2, 3, 'G322', '2026-07-17'),
    (79, 68, 2, 3, 'G303', '2026-07-17'),
    (80, 69, 1, 3, 'B330', '2026-07-17'),
    (81, 70, 2, 3, 'G324', '2026-07-17'),
    (82, 71, 3, 3, 'B218', '2026-07-17');

-- Fee payments (160 rows)
INSERT INTO fee_payment (payment_id, student_id, term_id, amount, payment_date, payment_method, transaction_ref) VALUES
    (1, 7, 1, 80000.00, '2025-07-11', 'Demand Draft', 'DD000019'),
    (2, 11, 1, 80000.00, '2025-07-11', 'Demand Draft', 'DD000035'),
    (3, 30, 1, 60000.00, '2025-07-11', 'Net Banking', 'RBUTXN2507110099'),
    (4, 8, 1, 80000.00, '2025-07-12', 'Card', 'RBUTXN2507120022'),
    (5, 16, 1, 100000.00, '2025-07-12', 'Net Banking', 'RBUTXN2507120050'),
    (6, 33, 1, 158000.00, '2025-07-12', 'UPI', 'RBUTXN2507120110'),
    (7, 3, 1, 138000.00, '2025-07-13', 'Demand Draft', 'DD000007'),
    (8, 23, 1, 105000.00, '2025-07-13', 'UPI', 'RBUTXN2507130075'),
    (9, 14, 1, 55000.00, '2025-07-14', 'Card', 'RBUTXN2507140044'),
    (10, 28, 1, 105000.00, '2025-07-14', 'Card', 'RBUTXN2507140092'),
    (11, 1, 1, 69000.00, '2025-07-16', 'Net Banking', 'RBUTXN2507160001'),
    (12, 4, 1, 45000.00, '2025-07-16', 'Demand Draft', 'DD000008'),
    (13, 6, 1, 135000.00, '2025-07-16', 'Net Banking', 'RBUTXN2507160017'),
    (14, 9, 1, 60000.00, '2025-07-16', 'Net Banking', 'RBUTXN2507160026'),
    (15, 10, 1, 40000.00, '2025-07-16', 'Card', 'RBUTXN2507160031'),
    (16, 17, 1, 27500.00, '2025-07-16', 'UPI', 'RBUTXN2507160053'),
    (17, 19, 1, 32500.00, '2025-07-16', 'Demand Draft', 'DD000061'),
    (18, 22, 1, 56500.00, '2025-07-16', 'UPI', 'RBUTXN2507160071'),
    (19, 25, 1, 30000.00, '2025-07-16', 'UPI', 'RBUTXN2507160081'),
    (20, 29, 1, 50000.00, '2025-07-16', 'Card', 'RBUTXN2507160094'),
    (21, 31, 1, 55000.00, '2025-07-16', 'Net Banking', 'RBUTXN2507160102'),
    (22, 32, 1, 55000.00, '2025-07-16', 'UPI', 'RBUTXN2507160106'),
    (23, 34, 1, 55000.00, '2025-07-16', 'Demand Draft', 'DD000113'),
    (24, 2, 1, 135000.00, '2025-07-18', 'UPI', 'RBUTXN2507180004'),
    (25, 5, 1, 138000.00, '2025-07-18', 'UPI', 'RBUTXN2507180013'),
    (26, 12, 1, 125000.00, '2025-07-18', 'Net Banking', 'RBUTXN2507180038'),
    (27, 13, 1, 100000.00, '2025-07-18', 'Net Banking', 'RBUTXN2507180041'),
    (28, 18, 1, 103000.00, '2025-07-18', 'UPI', 'RBUTXN2507180057'),
    (29, 26, 1, 108000.00, '2025-07-18', 'UPI', 'RBUTXN2507180085'),
    (30, 15, 1, 55000.00, '2025-07-19', 'Demand Draft', 'DD000047'),
    (31, 20, 1, 113000.00, '2025-07-19', 'UPI', 'RBUTXN2507190066'),
    (32, 21, 1, 113000.00, '2025-07-19', 'UPI', 'RBUTXN2507190068'),
    (33, 24, 1, 105000.00, '2025-07-19', 'UPI', 'RBUTXN2507190078'),
    (34, 27, 1, 108000.00, '2025-07-19', 'Demand Draft', 'DD000089'),
    (35, 35, 1, 110000.00, '2025-07-19', 'UPI', 'RBUTXN2507190118'),
    (36, 36, 1, 110000.00, '2025-07-19', 'Net Banking', 'RBUTXN2507190120'),
    (37, 29, 1, 50000.00, '2025-08-22', 'Card', 'RBUTXN2508220095'),
    (38, 10, 1, 40000.00, '2025-08-28', 'Card', 'RBUTXN2508280032'),
    (39, 4, 1, 45000.00, '2025-08-29', 'Demand Draft', 'DD000009'),
    (40, 22, 1, 56500.00, '2025-08-29', 'UPI', 'RBUTXN2508290072'),
    (41, 9, 1, 60000.00, '2025-09-02', 'Net Banking', 'RBUTXN2509020027'),
    (42, 17, 1, 27500.00, '2025-09-04', 'UPI', 'RBUTXN2509040054'),
    (43, 1, 1, 69000.00, '2025-09-05', 'Net Banking', 'RBUTXN2509050002'),
    (44, 19, 1, 32500.00, '2025-09-07', 'Demand Draft', 'DD000062'),
    (45, 31, 1, 55000.00, '2025-09-08', 'Net Banking', 'RBUTXN2509080103'),
    (46, 25, 1, 30000.00, '2025-09-12', 'UPI', 'RBUTXN2509120082'),
    (47, 32, 1, 55000.00, '2025-09-18', 'UPI', 'RBUTXN2509180107'),
    (48, 34, 1, 55000.00, '2025-09-18', 'Demand Draft', 'DD000114'),
    (49, 24, 2, 105000.00, '2026-01-02', 'UPI', 'RBUTXN2601020079'),
    (50, 2, 2, 135000.00, '2026-01-03', 'UPI', 'RBUTXN2601030005'),
    (51, 12, 2, 125000.00, '2026-01-03', 'UPI', 'RBUTXN2601030039'),
    (52, 13, 2, 100000.00, '2026-01-03', 'Demand Draft', 'DD000042'),
    (53, 17, 2, 55000.00, '2026-01-03', 'Demand Draft', 'DD000055'),
    (54, 27, 2, 108000.00, '2026-01-03', 'UPI', 'RBUTXN2601030090'),
    (55, 36, 2, 110000.00, '2026-01-03', 'Card', 'RBUTXN2601030121'),
    (56, 5, 2, 138000.00, '2026-01-04', 'Demand Draft', 'DD000014'),
    (57, 6, 2, 135000.00, '2026-01-04', 'UPI', 'RBUTXN2601040018'),
    (58, 16, 2, 100000.00, '2026-01-04', 'Net Banking', 'RBUTXN2601040051'),
    (59, 26, 2, 108000.00, '2026-01-04', 'Net Banking', 'RBUTXN2601040086'),
    (60, 31, 2, 110000.00, '2026-01-04', 'Card', 'RBUTXN2601040104'),
    (61, 7, 2, 80000.00, '2026-01-05', 'Demand Draft', 'DD000020'),
    (62, 11, 2, 80000.00, '2026-01-05', 'UPI', 'RBUTXN2601050036'),
    (63, 14, 2, 55000.00, '2026-01-05', 'Demand Draft', 'DD000045'),
    (64, 28, 2, 105000.00, '2026-01-05', 'Net Banking', 'RBUTXN2601050093'),
    (65, 19, 2, 65000.00, '2026-01-06', 'Demand Draft', 'DD000063'),
    (66, 22, 2, 113000.00, '2026-01-06', 'Demand Draft', 'DD000073'),
    (67, 4, 2, 45000.00, '2026-01-07', 'Demand Draft', 'DD000010'),
    (68, 8, 2, 80000.00, '2026-01-07', 'Net Banking', 'RBUTXN2601070023'),
    (69, 9, 2, 60000.00, '2026-01-07', 'Demand Draft', 'DD000028'),
    (70, 23, 2, 105000.00, '2026-01-07', 'Demand Draft', 'DD000076'),
    (71, 29, 2, 50000.00, '2026-01-07', 'UPI', 'RBUTXN2601070096'),
    (72, 34, 2, 55000.00, '2026-01-07', 'Demand Draft', 'DD000115'),
    (73, 15, 2, 55000.00, '2026-01-08', 'UPI', 'RBUTXN2601080048'),
    (74, 21, 2, 113000.00, '2026-01-08', 'UPI', 'RBUTXN2601080069'),
    (75, 30, 2, 60000.00, '2026-01-08', 'Demand Draft', 'DD000100'),
    (76, 35, 2, 110000.00, '2026-01-08', 'UPI', 'RBUTXN2601080119'),
    (77, 10, 2, 80000.00, '2026-01-09', 'UPI', 'RBUTXN2601090033'),
    (78, 20, 2, 113000.00, '2026-01-09', 'Demand Draft', 'DD000067'),
    (79, 32, 2, 110000.00, '2026-01-09', 'UPI', 'RBUTXN2601090108'),
    (80, 1, 2, 138000.00, '2026-01-10', 'Net Banking', 'RBUTXN2601100003'),
    (81, 18, 2, 103000.00, '2026-01-10', 'Card', 'RBUTXN2601100058'),
    (82, 25, 2, 60000.00, '2026-01-10', 'Card', 'RBUTXN2601100083'),
    (83, 33, 2, 158000.00, '2026-01-10', 'UPI', 'RBUTXN2601100111'),
    (84, 34, 2, 55000.00, '2026-02-20', 'Demand Draft', 'DD000116'),
    (85, 29, 2, 50000.00, '2026-02-25', 'UPI', 'RBUTXN2602250097'),
    (86, 4, 2, 45000.00, '2026-03-02', 'Demand Draft', 'DD000011'),
    (87, 9, 2, 60000.00, '2026-03-04', 'Demand Draft', 'DD000029'),
    (88, 34, 3, 110000.00, '2026-07-10', 'Demand Draft', 'DD000117'),
    (89, 44, 3, 80000.00, '2026-07-10', 'UPI', 'RBUTXN2607100131'),
    (90, 13, 3, 100000.00, '2026-07-11', 'Net Banking', 'RBUTXN2607110043'),
    (91, 14, 3, 55000.00, '2026-07-11', 'Card', 'RBUTXN2607110046'),
    (92, 25, 3, 60000.00, '2026-07-11', 'UPI', 'RBUTXN2607110084'),
    (93, 33, 3, 158000.00, '2026-07-11', 'Net Banking', 'RBUTXN2607110112'),
    (94, 37, 3, 90000.00, '2026-07-11', 'Net Banking', 'RBUTXN2607110123'),
    (95, 56, 3, 113000.00, '2026-07-11', 'Card', 'RBUTXN2607110142'),
    (96, 2, 3, 135000.00, '2026-07-12', 'UPI', 'RBUTXN2607120006'),
    (97, 15, 3, 55000.00, '2026-07-12', 'Net Banking', 'RBUTXN2607120049'),
    (98, 16, 3, 100000.00, '2026-07-12', 'Demand Draft', 'DD000052'),
    (99, 31, 3, 110000.00, '2026-07-12', 'UPI', 'RBUTXN2607120105'),
    (100, 48, 3, 120000.00, '2026-07-12', 'UPI', 'RBUTXN2607120135'),
    (101, 57, 3, 113000.00, '2026-07-12', 'Net Banking', 'RBUTXN2607120143'),
    (102, 21, 3, 113000.00, '2026-07-13', 'UPI', 'RBUTXN2607130070'),
    (103, 22, 3, 113000.00, '2026-07-13', 'Net Banking', 'RBUTXN2607130074'),
    (104, 23, 3, 105000.00, '2026-07-13', 'Demand Draft', 'DD000077'),
    (105, 50, 3, 55000.00, '2026-07-13', 'UPI', 'RBUTXN2607130137'),
    (106, 53, 3, 103000.00, '2026-07-13', 'Net Banking', 'RBUTXN2607130140'),
    (107, 62, 3, 100000.00, '2026-07-13', 'Net Banking', 'RBUTXN2607130150'),
    (108, 7, 3, 80000.00, '2026-07-14', 'Demand Draft', 'DD000021'),
    (109, 12, 3, 125000.00, '2026-07-14', 'UPI', 'RBUTXN2607140040'),
    (110, 29, 3, 100000.00, '2026-07-14', 'UPI', 'RBUTXN2607140098'),
    (111, 58, 3, 65000.00, '2026-07-14', 'Net Banking', 'RBUTXN2607140144'),
    (112, 72, 3, 110000.00, '2026-07-14', 'UPI', 'RBUTXN2607140160'),
    (113, 4, 3, 90000.00, '2026-07-15', 'UPI', 'RBUTXN2607150012'),
    (114, 5, 3, 69000.00, '2026-07-15', 'Net Banking', 'RBUTXN2607150015'),
    (115, 8, 3, 40000.00, '2026-07-15', 'Demand Draft', 'DD000024'),
    (116, 10, 3, 80000.00, '2026-07-15', 'UPI', 'RBUTXN2607150034'),
    (117, 18, 3, 51500.00, '2026-07-15', 'UPI', 'RBUTXN2607150059'),
    (118, 19, 3, 32500.00, '2026-07-15', 'Net Banking', 'RBUTXN2607150064'),
    (119, 26, 3, 54000.00, '2026-07-15', 'Card', 'RBUTXN2607150087'),
    (120, 40, 3, 65000.00, '2026-07-15', 'Net Banking', 'RBUTXN2607150126'),
    (121, 41, 3, 45000.00, '2026-07-15', 'Card', 'RBUTXN2607150128'),
    (122, 45, 3, 128000.00, '2026-07-15', 'Card', 'RBUTXN2607150132'),
    (123, 52, 3, 50000.00, '2026-07-15', 'Net Banking', 'RBUTXN2607150138'),
    (124, 59, 3, 32500.00, '2026-07-15', 'Net Banking', 'RBUTXN2607150145'),
    (125, 60, 3, 56500.00, '2026-07-15', 'UPI', 'RBUTXN2607150147'),
    (126, 65, 3, 50000.00, '2026-07-15', 'Demand Draft', 'DD000153'),
    (127, 66, 3, 105000.00, '2026-07-15', 'Net Banking', 'RBUTXN2607150155'),
    (128, 70, 3, 79000.00, '2026-07-15', 'UPI', 'RBUTXN2607150158'),
    (129, 9, 3, 60000.00, '2026-07-16', 'UPI', 'RBUTXN2607160030'),
    (130, 17, 3, 27500.00, '2026-07-16', 'UPI', 'RBUTXN2607160056'),
    (131, 24, 3, 52500.00, '2026-07-16', 'Demand Draft', 'DD000080'),
    (132, 27, 3, 108000.00, '2026-07-16', 'Card', 'RBUTXN2607160091'),
    (133, 30, 3, 30000.00, '2026-07-16', 'Demand Draft', 'DD000101'),
    (134, 32, 3, 110000.00, '2026-07-16', 'Card', 'RBUTXN2607160109'),
    (135, 36, 3, 55000.00, '2026-07-16', 'Demand Draft', 'DD000122'),
    (136, 38, 3, 67500.00, '2026-07-16', 'Net Banking', 'RBUTXN2607160124'),
    (137, 39, 3, 65000.00, '2026-07-16', 'UPI', 'RBUTXN2607160125'),
    (138, 42, 3, 45000.00, '2026-07-16', 'Net Banking', 'RBUTXN2607160130'),
    (139, 47, 3, 128000.00, '2026-07-16', 'UPI', 'RBUTXN2607160134'),
    (140, 61, 3, 108000.00, '2026-07-16', 'Demand Draft', 'DD000149'),
    (141, 63, 3, 30000.00, '2026-07-16', 'UPI', 'RBUTXN2607160151'),
    (142, 64, 3, 30000.00, '2026-07-16', 'Net Banking', 'RBUTXN2607160152'),
    (143, 67, 3, 79000.00, '2026-07-16', 'Net Banking', 'RBUTXN2607160156'),
    (144, 11, 3, 80000.00, '2026-07-17', 'Card', 'RBUTXN2607170037'),
    (145, 49, 3, 100000.00, '2026-07-17', 'Demand Draft', 'DD000136'),
    (146, 55, 3, 65000.00, '2026-07-17', 'UPI', 'RBUTXN2607170141'),
    (147, 46, 3, 128000.00, '2026-07-18', 'Demand Draft', 'DD000133'),
    (148, 68, 3, 158000.00, '2026-07-18', 'UPI', 'RBUTXN2607180157'),
    (149, 40, 3, 65000.00, '2026-08-20', 'Net Banking', 'RBUTXN2608200127'),
    (150, 60, 3, 56500.00, '2026-08-22', 'UPI', 'RBUTXN2608220148'),
    (151, 65, 3, 50000.00, '2026-08-22', 'Demand Draft', 'DD000154'),
    (152, 19, 3, 32500.00, '2026-08-23', 'Net Banking', 'RBUTXN2608230065'),
    (153, 70, 3, 79000.00, '2026-08-24', 'UPI', 'RBUTXN2608240159'),
    (154, 18, 3, 51500.00, '2026-08-25', 'UPI', 'RBUTXN2608250060'),
    (155, 8, 3, 40000.00, '2026-08-28', 'Demand Draft', 'DD000025'),
    (156, 26, 3, 54000.00, '2026-09-06', 'Card', 'RBUTXN2609060088'),
    (157, 59, 3, 32500.00, '2026-09-09', 'Net Banking', 'RBUTXN2609090146'),
    (158, 52, 3, 50000.00, '2026-09-10', 'Net Banking', 'RBUTXN2609100139'),
    (159, 41, 3, 45000.00, '2026-09-15', 'Card', 'RBUTXN2609150129'),
    (160, 5, 3, 69000.00, '2026-09-17', 'Net Banking', 'RBUTXN2609170016');

-- =====================================================================
-- VIEWS : saved queries you can use like a table  (SELECT * FROM view_name)
-- =====================================================================

-- V1. Student list with programme, department, school and CGPA
CREATE VIEW v_student_details AS
SELECT s.student_id,
       s.enrollment_no,
       CONCAT(s.first_name, ' ', s.last_name) AS student_name,
       s.gender,
       p.program_code,
       d.dept_name,
       sc.school_name,
       s.admission_year,
       s.current_semester,
       s.city,
       s.status,
       fn_cgpa(s.student_id) AS cgpa
FROM student s
JOIN program p     ON p.program_id = s.program_id
JOIN department d  ON d.dept_id    = p.dept_id
JOIN school sc     ON sc.school_id = d.school_id;

-- V2. Every class (course offering) with teacher, room and seats left
CREATE VIEW v_course_offerings AS
SELECT o.offering_id,
       t.term_name,
       c.course_code,
       c.course_name,
       c.credits,
       CONCAT(f.first_name, ' ', f.last_name) AS teacher,
       r.room_number,
       o.max_students,
       (SELECT COUNT(*) FROM enrollment e
         WHERE e.offering_id = o.offering_id AND e.status IN ('Enrolled', 'Completed')) AS students,
       o.max_students - (SELECT COUNT(*) FROM enrollment e
         WHERE e.offering_id = o.offering_id AND e.status IN ('Enrolled', 'Completed')) AS seats_left
FROM course_offering o
JOIN academic_term t ON t.term_id    = o.term_id
JOIN course c        ON c.course_id  = o.course_id
JOIN faculty f       ON f.faculty_id = o.faculty_id
JOIN classroom r     ON r.room_id    = o.room_id;

-- V3. Marks and grades of every student in every course
CREATE VIEW v_student_results AS
SELECT s.student_id,
       s.enrollment_no,
       CONCAT(s.first_name, ' ', s.last_name) AS student_name,
       t.term_id,
       t.term_name,
       c.course_code,
       c.course_name,
       c.credits,
       r.internal_marks,
       r.external_marks,
       r.total_marks,
       r.grade,
       r.grade_point
FROM exam_result r
JOIN enrollment e      ON e.enrollment_id = r.enrollment_id
JOIN student s         ON s.student_id    = e.student_id
JOIN course_offering o ON o.offering_id   = e.offering_id
JOIN academic_term t   ON t.term_id       = o.term_id
JOIN course c          ON c.course_id     = o.course_id;

-- V4. Students below 75% attendance in classes that are running now
CREATE VIEW v_attendance_shortage AS
SELECT s.enrollment_no,
       CONCAT(s.first_name, ' ', s.last_name) AS student_name,
       c.course_code,
       c.course_name,
       e.classes_held,
       e.classes_attended,
       ROUND(100.0 * e.classes_attended / e.classes_held, 1) AS attendance_percent
FROM enrollment e
JOIN student s         ON s.student_id  = e.student_id
JOIN course_offering o ON o.offering_id = e.offering_id
JOIN course c          ON c.course_id   = o.course_id
WHERE e.status = 'Enrolled'
  AND e.classes_held > 0
  AND 100.0 * e.classes_attended / e.classes_held < 75;

-- V5. Fee status of each student for each semester they studied
CREATE VIEW v_fee_status AS
SELECT x.student_id, x.enrollment_no, x.student_name, x.term_name,
       x.semester_fee, x.hostel_fee,
       x.semester_fee + x.hostel_fee AS total_due,
       x.paid,
       x.semester_fee + x.hostel_fee - x.paid AS balance
FROM (SELECT s.student_id,
             s.enrollment_no,
             CONCAT(s.first_name, ' ', s.last_name) AS student_name,
             t.term_id,
             t.term_name,
             ROUND(p.annual_fee / 2, 2) AS semester_fee,
             COALESCE((SELECT h.fee_per_semester FROM hostel_allotment ha
                         JOIN hostel h ON h.hostel_id = ha.hostel_id
                        WHERE ha.student_id = s.student_id AND ha.term_id = t.term_id), 0) AS hostel_fee,
             COALESCE((SELECT SUM(fp.amount) FROM fee_payment fp
                        WHERE fp.student_id = s.student_id AND fp.term_id = t.term_id), 0) AS paid
      FROM student s
      JOIN program p ON p.program_id = s.program_id
      JOIN academic_term t
        ON EXISTS (SELECT 1 FROM enrollment e
                     JOIN course_offering o ON o.offering_id = e.offering_id
                    WHERE e.student_id = s.student_id AND o.term_id = t.term_id)) x;

-- V6. Teaching load of each teacher in each semester
CREATE VIEW v_faculty_workload AS
SELECT f.faculty_id,
       CONCAT(f.first_name, ' ', f.last_name) AS teacher,
       f.designation,
       d.dept_name,
       t.term_name,
       COUNT(o.offering_id) AS classes,
       SUM(c.credits) AS credit_hours,
       SUM(COALESCE(ec.students, 0)) AS students_taught
FROM faculty f
JOIN department d      ON d.dept_id    = f.dept_id
JOIN course_offering o ON o.faculty_id = f.faculty_id
JOIN course c          ON c.course_id  = o.course_id
JOIN academic_term t   ON t.term_id    = o.term_id
LEFT JOIN (SELECT offering_id, COUNT(*) AS students
             FROM enrollment
            WHERE status IN ('Enrolled', 'Completed')
            GROUP BY offering_id) ec ON ec.offering_id = o.offering_id
GROUP BY f.faculty_id, f.first_name, f.last_name, f.designation, d.dept_name, t.term_id, t.term_name;

-- =====================================================================
-- STORED PROCEDURES : ready-made programs you run with CALL
-- =====================================================================
DELIMITER $$

-- P1. Register a student in a class (the trigger checks all the rules)
--     Example: CALL sp_enroll_student(37, 41);
CREATE PROCEDURE sp_enroll_student(IN p_student_id INT, IN p_offering_id INT)
BEGIN
    INSERT INTO enrollment (student_id, offering_id, enrolled_on, status)
    VALUES (p_student_id, p_offering_id, CURRENT_DATE, 'Enrolled');
    SELECT LAST_INSERT_ID() AS new_enrollment_id;
END$$

-- P2. Save marks for an enrollment. If marks already exist they are updated.
--     The triggers fill in the grade and mark the enrollment Completed.
--     Example: CALL sp_record_result(<enrollment_id>, 35, 52, '2027-01-15');
CREATE PROCEDURE sp_record_result(IN p_enrollment_id INT, IN p_internal INT,
                                  IN p_external INT, IN p_result_date DATE)
BEGIN
    INSERT INTO exam_result (enrollment_id, internal_marks, external_marks, result_date)
    VALUES (p_enrollment_id, p_internal, p_external, p_result_date)
    ON DUPLICATE KEY UPDATE internal_marks = p_internal,
                            external_marks = p_external,
                            result_date    = p_result_date;
    SELECT * FROM exam_result WHERE enrollment_id = p_enrollment_id;
END$$

-- P3. Mark sheet (transcript) of one student, with SGPA for each semester
--     Example: CALL sp_student_transcript(1);
CREATE PROCEDURE sp_student_transcript(IN p_student_id INT)
BEGIN
    SELECT term_name, course_code, course_name, credits,
           internal_marks, external_marks, total_marks, grade,
           fn_sgpa(student_id, term_id) AS sgpa
    FROM v_student_results
    WHERE student_id = p_student_id
    ORDER BY term_id, course_code;
    SELECT fn_cgpa(p_student_id) AS cgpa;
END$$

DELIMITER ;

-- Done. Try: SELECT * FROM v_student_details;
