-- =====================================================================
--  RBU UNIVERSITY MANAGEMENT - 25 SAMPLE QUERIES FOR THE PROJECT DEMO
--  These work on BOTH MySQL 8 and PostgreSQL.
--  Run the main script first, then:
--     MySQL users      : USE rbu_db;
--     PostgreSQL users : SET search_path TO rbu;
--  Queries go from easy (1) to advanced (25).
-- =====================================================================


-- ---------------------------------------------------------------------
-- PART A : BASIC SELECT, WHERE, ORDER BY
-- ---------------------------------------------------------------------

-- Q1. Students admitted in 2026, A to Z by first name
SELECT enrollment_no, first_name, last_name, city
FROM student
WHERE admission_year = 2026
ORDER BY first_name;

-- Q2. Students who are not active (dropped out or suspended)
SELECT enrollment_no, first_name, last_name, status
FROM student
WHERE status <> 'Active';

-- Q3. All professors
SELECT emp_code, first_name, last_name, qualification, joining_date
FROM faculty
WHERE designation = 'Professor'
ORDER BY joining_date;

-- Q4. Postgraduate programmes and their yearly fee, costliest first
SELECT program_name, duration_years, annual_fee
FROM program
WHERE degree_level = 'PG'
ORDER BY annual_fee DESC;

-- Q5. Lab and project courses (pattern search on course code with LIKE)
SELECT course_code, course_name, course_type, credits
FROM course
WHERE course_type IN ('Lab', 'Project') OR course_code LIKE 'CS1%';


-- ---------------------------------------------------------------------
-- PART B : AGGREGATE FUNCTIONS, GROUP BY, HAVING
-- ---------------------------------------------------------------------

-- Q6. Number of students in each programme and batch
SELECT p.program_code, s.admission_year, COUNT(*) AS students
FROM student s
JOIN program p ON p.program_id = s.program_id
GROUP BY p.program_code, s.admission_year
ORDER BY p.program_code, s.admission_year;

-- Q7. Boys and girls in each programme (CASE turns rows into columns)
SELECT p.program_code,
       SUM(CASE WHEN s.gender = 'M' THEN 1 ELSE 0 END) AS boys,
       SUM(CASE WHEN s.gender = 'F' THEN 1 ELSE 0 END) AS girls
FROM student s
JOIN program p ON p.program_id = s.program_id
GROUP BY p.program_code;

-- Q8. How many students got each grade
SELECT grade, COUNT(*) AS students
FROM exam_result
GROUP BY grade, grade_point
ORDER BY grade_point DESC;

-- Q9. Departments with more than 3 teachers (HAVING filters groups)
SELECT d.dept_name, COUNT(*) AS teachers
FROM faculty f
JOIN department d ON d.dept_id = f.dept_id
GROUP BY d.dept_name
HAVING COUNT(*) > 3;

-- Q10. Average marks in each course of the Odd Semester 2025-26
SELECT course_code, course_name, COUNT(*) AS students, ROUND(AVG(total_marks), 1) AS avg_marks
FROM v_student_results
WHERE term_name = 'Odd Semester 2025-26'
GROUP BY course_code, course_name
ORDER BY avg_marks DESC;


-- ---------------------------------------------------------------------
-- PART C : JOINS (combining tables)
-- ---------------------------------------------------------------------

-- Q11. University structure: school -> department -> programme (3-table join)
SELECT sc.school_name, d.dept_name, p.program_name, p.degree_level
FROM school sc
JOIN department d ON d.school_id = sc.school_id
JOIN program p    ON p.dept_id   = d.dept_id
ORDER BY sc.school_name, d.dept_name;

-- Q12. Deans and heads of department with their names
SELECT 'Dean' AS post, sc.school_name AS of_unit, CONCAT(f.first_name, ' ', f.last_name) AS name
FROM school sc JOIN faculty f ON f.faculty_id = sc.dean_faculty_id
UNION ALL
SELECT 'HOD', d.dept_name, CONCAT(f.first_name, ' ', f.last_name)
FROM department d JOIN faculty f ON f.faculty_id = d.hod_faculty_id;

-- Q13. Syllabus of B.Tech CSE (programme 1), semester by semester
SELECT pc.semester_no, c.course_code, c.course_name, c.credits, d.dept_code AS taught_by
FROM program_course pc
JOIN course c     ON c.course_id = pc.course_id
JOIN department d ON d.dept_id   = c.dept_id
WHERE pc.program_id = 1
ORDER BY pc.semester_no, c.course_code;

-- Q14. Teachers who are not teaching any class this semester (LEFT JOIN + IS NULL)
SELECT f.faculty_id, f.first_name, f.last_name, f.designation
FROM faculty f
LEFT JOIN course_offering o ON o.faculty_id = f.faculty_id AND o.term_id = 3
WHERE o.offering_id IS NULL;

-- Q15. Courses shared by more than one programme
SELECT c.course_code, c.course_name, COUNT(*) AS programmes
FROM program_course pc
JOIN course c ON c.course_id = pc.course_id
GROUP BY c.course_code, c.course_name
HAVING COUNT(*) > 1
ORDER BY programmes DESC;


-- ---------------------------------------------------------------------
-- PART D : SUBQUERIES
-- ---------------------------------------------------------------------

-- Q16. Students whose CGPA is above the university average
SELECT enrollment_no, student_name, program_code, cgpa
FROM v_student_details
WHERE cgpa > (SELECT AVG(cgpa) FROM v_student_details)
ORDER BY cgpa DESC;

-- Q17. Students who failed at least one course (EXISTS)
SELECT s.enrollment_no, s.first_name, s.last_name
FROM student s
WHERE EXISTS (SELECT 1
                FROM exam_result r
                JOIN enrollment e ON e.enrollment_id = r.enrollment_id
               WHERE e.student_id = s.student_id AND r.grade = 'F');

-- Q18. Highest marks in every course and who scored it (correlated subquery)
SELECT r.term_name, r.course_code, r.student_name, r.total_marks
FROM v_student_results r
WHERE r.total_marks = (SELECT MAX(x.total_marks)
                         FROM v_student_results x
                        WHERE x.course_code = r.course_code AND x.term_id = r.term_id)
ORDER BY r.term_id, r.course_code;


-- ---------------------------------------------------------------------
-- PART E : REPORTS FOR THE UNIVERSITY OFFICE
-- ---------------------------------------------------------------------

-- Q19. Students with pending fees this semester (uses view v_fee_status)
SELECT enrollment_no, student_name, total_due, paid, balance
FROM v_fee_status
WHERE term_name = 'Odd Semester 2026-27' AND balance > 0
ORDER BY balance DESC;

-- Q20. Fee collected in each semester by payment method
SELECT t.term_name, fp.payment_method, COUNT(*) AS payments, SUM(fp.amount) AS collected
FROM fee_payment fp
JOIN academic_term t ON t.term_id = fp.term_id
GROUP BY t.term_name, fp.payment_method
ORDER BY t.term_name, collected DESC;

-- Q21. Attendance shortage list (below 75%) for running classes
SELECT * FROM v_attendance_shortage
ORDER BY attendance_percent;

-- Q22. Hostel occupancy this semester
SELECT h.hostel_name, h.hostel_type, h.capacity, COUNT(ha.allotment_id) AS occupied,
       h.capacity - COUNT(ha.allotment_id) AS free_beds
FROM hostel h
LEFT JOIN hostel_allotment ha ON ha.hostel_id = h.hostel_id AND ha.term_id = 3
GROUP BY h.hostel_id, h.hostel_name, h.hostel_type, h.capacity;


-- ---------------------------------------------------------------------
-- PART F : ADVANCED (functions, window functions, CTE)
-- ---------------------------------------------------------------------

-- Q23. SGPA of every 2025-batch student in both finished semesters (stored function)
SELECT s.enrollment_no,
       CONCAT(s.first_name, ' ', s.last_name) AS student_name,
       fn_sgpa(s.student_id, 1) AS sgpa_sem1,
       fn_sgpa(s.student_id, 2) AS sgpa_sem2,
       fn_cgpa(s.student_id)    AS cgpa
FROM student s
WHERE s.admission_year = 2025
ORDER BY cgpa DESC;

-- Q24. Toppers: rank students by CGPA inside each programme
--      DENSE_RANK() OVER (...) is a "window function": it ranks rows without merging them
SELECT program_code, enrollment_no, student_name, cgpa,
       DENSE_RANK() OVER (PARTITION BY program_code ORDER BY cgpa DESC) AS rank_in_program
FROM v_student_details
WHERE cgpa IS NOT NULL
ORDER BY program_code, rank_in_program;

-- Q25. Pass percentage of each course
--      WITH ... AS (...) is a "CTE": a named temporary result used in the main query
WITH course_stats AS (
    SELECT course_code, course_name,
           COUNT(*) AS appeared,
           SUM(CASE WHEN grade <> 'F' THEN 1 ELSE 0 END) AS passed
    FROM v_student_results
    GROUP BY course_code, course_name
)
SELECT course_code, course_name, appeared, passed,
       ROUND(100.0 * passed / appeared, 1) AS pass_percent
FROM course_stats
ORDER BY pass_percent, course_code;


-- =====================================================================
-- BONUS : VIEWS, PROCEDURES AND TRIGGERS DEMO
-- =====================================================================

-- Views (saved queries)
SELECT * FROM v_student_details;
SELECT * FROM v_course_offerings WHERE term_name = 'Odd Semester 2026-27';
SELECT * FROM v_faculty_workload WHERE term_name = 'Odd Semester 2026-27';

-- Functions on their own
SELECT fn_grade(83) AS grade, fn_grade_point(83) AS grade_point;

-- Procedures (remove the -- at the start of a line to run it)
--   Mark sheet of Kritika Bose (student 1):
--     MySQL:       CALL sp_student_transcript(1);
--     PostgreSQL:  SELECT * FROM sp_student_transcript(1);
--   Register Ishaan Arora (student 37, B.Tech CSE) in Database Management Systems (class 40):
--     CALL sp_enroll_student(37, 40);
--   Save end-semester marks for Kritika's DBMS enrollment (9); run it again with
--   new marks and the grade changes by itself:
--     CALL sp_record_result(9, 32, 48, '2027-01-15');

-- Trigger demos: each line below should FAIL with a clear message
--   BCA student (49) into Analog Electronics, which is not in BCA:
--     CALL sp_enroll_student(49, 44);
--   Suspended student (20) tries to join a class:
--     CALL sp_enroll_student(20, 40);
--   A boy (student 37) placed in the girls' hostel:
--     INSERT INTO hostel_allotment (student_id, hostel_id, term_id, room_no, allotted_on)
--     VALUES (37, 2, 3, 'G101', '2026-12-02');
