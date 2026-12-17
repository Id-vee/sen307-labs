-- =========================================
-- VUA SEN307 DATABASE SYSTEMS
-- WEEK 9 PRACTICAL
-- LAB 7: VIEWS, STORED PROCEDURES AND TRIGGERS
-- =========================================

USE sen307_vug_sen_24_11273;

--Part 1: Create View 
CREATE OR REPLACE VIEW student_course_summary AS
SELECT s.student_id, s.matric_no, s.full_name,
       COUNT(e.course_id) AS total_courses
FROM Student s
LEFT JOIN Enrolment e ON s.student_id = e.student_id
GROUP BY s.student_id, s.matric_no, s.full_name;

--Using the View
SELECT *
FROM student_course_summary
ORDER BY total_courses DESC;

SELECT *
FROM student_course_summary
WHERE total_courses >= 3
ORDER BY total_courses DESC;

-- A view is better than copying the same JOIN into every query
-- because it allows us to reuse a saved query, reduces repetition,
-- and makes database queries easier to maintain.


-- =========================================
-- PART 2: STORED PROCEDURE
-- Procedure: enroll_student
-- =========================================

DROP PROCEDURE IF EXISTS enroll_student;

DELIMITER //

CREATE PROCEDURE enroll_student(
    IN p_student_id INT,
    IN p_course_id INT
)
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM Enrolment
        WHERE student_id = p_student_id
        AND course_id = p_course_id
    ) THEN

        INSERT INTO Enrolment (student_id, course_id)
        VALUES (p_student_id, p_course_id);

        SELECT 'Enrolment successful' AS message;

    ELSE

        SELECT 'Student is already registered for this course' AS message;

    END IF;
END //

DELIMITER ;

--Test a successful enrolment
CALL enroll_student(2, 5);

--Test duplicate enrolment
CALL enroll_student(2, 5);


-- =========================================
-- PART 3: TRIGGER
-- Trigger: trg_enrolment_capacity
-- Maximum capacity: 40 students per course per session
-- =========================================

DROP TRIGGER IF EXISTS trg_enrolment_capacity;

DELIMITER //

CREATE TRIGGER trg_enrolment_capacity
BEFORE INSERT ON Enrolment
FOR EACH ROW
BEGIN
    DECLARE current_count INT;

    SELECT COUNT(*) INTO current_count
    FROM Enrolment
    WHERE course_id = NEW.course_id
      AND academic_session = NEW.academic_session;

    IF current_count >= 40 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Enrolment rejected: course has reached its maximum capacity of 40 students';
    END IF;
END //

DELIMITER ;

--Create 40 temporary test students
SET SESSION cte_max_recursion_depth = 1000;
INSERT INTO Student (matric_no, full_name)
WITH RECURSIVE seq(n) AS (SELECT 1 UNION ALL SELECT n + 1 FROM seq WHERE n < 40)
SELECT CONCAT('CAP', LPAD(n, 4, '0')), CONCAT('Capacity Test ', n) FROM seq;


--Testing the Trigger
CALL enroll_student(86, 3);