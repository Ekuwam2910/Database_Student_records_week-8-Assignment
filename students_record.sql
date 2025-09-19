
-- Student Records Database Schema (MySQL)
-- This Includes: departments, semesters, courses, instructors, students, profiles,
-- sections, course_instructors, course_prerequisites, enrollments
-- Relationships showcased: One-to-One (students -> student_profiles),
-- One-to-Many (department -> courses, instructor -> students as advisor),
-- Many-to-Many (students <-> sections via enrollments, instructors <-> courses via course_instructors)

DROP DATABASE IF EXISTS `student_records_db`;
CREATE DATABASE `student_records_db`
  DEFAULT CHARACTER SET = utf8mb4
  DEFAULT COLLATE = utf8mb4_unicode_ci;
USE `student_records_db`;


-- Departments

CREATE TABLE departments (
  department_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(150) NOT NULL,
  code VARCHAR(10) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_departments_name (name),
  UNIQUE KEY uq_departments_code (code)
) 

-- Semesters

CREATE TABLE semesters (
  semester_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  year YEAR NOT NULL,
  term ENUM('Spring','Summer','Fall','Winter') NOT NULL,
  start_date DATE,
  end_date DATE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_semester_year_term (year, term)
) 


-- Courses

CREATE TABLE courses (
  course_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  department_id INT UNSIGNED NOT NULL,
  code VARCHAR(20) NOT NULL,
  title VARCHAR(255) NOT NULL,
  description TEXT,
  credits TINYINT UNSIGNED NOT NULL DEFAULT 3,
  level ENUM('Undergraduate','Postgraduate') DEFAULT 'Undergraduate',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_courses_code (code),
  INDEX idx_courses_department (department_id),
  CONSTRAINT fk_courses_department FOREIGN KEY (department_id)
    REFERENCES departments(department_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) 

-- Instructors

CREATE TABLE instructors (
  instructor_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  employee_number VARCHAR(30) NOT NULL,
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100) NOT NULL,
  email VARCHAR(255),
  phone VARCHAR(20),
  hire_date DATE,
  department_id INT UNSIGNED,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_instructors_employee_number (employee_number),
  UNIQUE KEY uq_instructors_email (email),
  INDEX idx_instructors_department (department_id),
  CONSTRAINT fk_instructors_department FOREIGN KEY (department_id)
    REFERENCES departments(department_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE
) 


-- Make department chair a (nullable) FK to instructors.
-- This is added after instructors table exists to avoid circular dependency.
-- The UNIQUE constraint ensures an instructor can be chair of at most one department.

ALTER TABLE departments
  ADD COLUMN chair_id INT UNSIGNED NULL AFTER updated_at,
  ADD CONSTRAINT fk_departments_chair FOREIGN KEY (chair_id)
    REFERENCES instructors(instructor_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE,
  ADD UNIQUE KEY uq_departments_chair (chair_id);

-- Students
-- One-to-Many: an instructor may advise many students (advisor_id)

CREATE TABLE students (
  student_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  student_number VARCHAR(20) NOT NULL,
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100) NOT NULL,
  email VARCHAR(255),
  phone VARCHAR(20),
  date_of_birth DATE,
  gender ENUM('Male','Female','Other') DEFAULT 'Other',
  enrollment_date DATE DEFAULT (CURRENT_DATE),
  status ENUM('active','inactive','graduated','suspended') DEFAULT 'active',
  advisor_id INT UNSIGNED NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_students_student_number (student_number),
  UNIQUE KEY uq_students_email (email),
  INDEX idx_students_advisor (advisor_id),
  CONSTRAINT fk_students_advisor FOREIGN KEY (advisor_id)
    REFERENCES instructors(instructor_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE
) 


-- Student Profiles (One-to-One with students)
-- student_profiles.student_id is both PK and FK to students.student_id.
-- Deleting a student cascades to profile.

CREATE TABLE student_profiles (
  student_id INT UNSIGNED PRIMARY KEY,
  national_id VARCHAR(50),
  address_line1 VARCHAR(255),
  address_line2 VARCHAR(255),
  city VARCHAR(100),
  state VARCHAR(100),
  postal_code VARCHAR(20),
  country VARCHAR(100) DEFAULT 'Kenya',
  emergency_contact_name VARCHAR(150),
  emergency_contact_phone VARCHAR(20),
  notes TEXT,
  CONSTRAINT uq_student_profiles_national_id UNIQUE (national_id),
  CONSTRAINT fk_student_profiles_student FOREIGN KEY (student_id)
    REFERENCES students(student_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) 


-- Sections (specific offering of a course in a semester)
-- One-to-Many: course -> sections

CREATE TABLE sections (
  section_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  course_id INT UNSIGNED NOT NULL,
  semester_id INT UNSIGNED NOT NULL,
  section_code VARCHAR(10) NOT NULL,
  capacity SMALLINT UNSIGNED DEFAULT 30,
  room VARCHAR(50),
  schedule VARCHAR(255),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_sections_course (course_id),
  INDEX idx_sections_semester (semester_id),
  UNIQUE KEY uq_section_unique (course_id, semester_id, section_code),
  CONSTRAINT fk_sections_course FOREIGN KEY (course_id)
    REFERENCES courses(course_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_sections_semester FOREIGN KEY (semester_id)
    REFERENCES semesters(semester_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
)

-- Course - Instructors (Many-to-Many)
-- A course may have many instructors and an instructor may teach many courses.

CREATE TABLE course_instructors (
  course_id INT UNSIGNED NOT NULL,
  instructor_id INT UNSIGNED NOT NULL,
  role ENUM('Lecturer','Assistant','Coordinator','Tutor') DEFAULT 'Lecturer',
  assigned_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (course_id, instructor_id),
  INDEX idx_ci_course (course_id),
  INDEX idx_ci_instructor (instructor_id),
  CONSTRAINT fk_ci_course FOREIGN KEY (course_id)
    REFERENCES courses(course_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_ci_instructor FOREIGN KEY (instructor_id)
    REFERENCES instructors(instructor_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) 


-- Course Prerequisites (Self-referential Many-to-Many)
-- course_id depends on prerequisite_course_id

CREATE TABLE course_prerequisites (
  course_id INT UNSIGNED NOT NULL,
  prerequisite_course_id INT UNSIGNED NOT NULL,
  PRIMARY KEY (course_id, prerequisite_course_id),
  INDEX idx_cp_course (course_id),
  INDEX idx_cp_prereq (prerequisite_course_id),
  CONSTRAINT fk_cp_course FOREIGN KEY (course_id)
    REFERENCES courses(course_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_cp_prereq FOREIGN KEY (prerequisite_course_id)
    REFERENCES courses(course_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
) 


-- Enrollments (Many-to-Many between students and sections)
-- Composite PK prevents duplicate enrollments.

CREATE TABLE enrollments (
  student_id INT UNSIGNED NOT NULL,
  section_id INT UNSIGNED NOT NULL,
  enrolled_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  status ENUM('enrolled','dropped','completed','withdrawn') DEFAULT 'enrolled',
  numeric_grade DECIMAL(5,2) NULL,
  letter_grade VARCHAR(3) NULL,
  PRIMARY KEY (student_id, section_id),
  INDEX idx_enrollments_student (student_id),
  INDEX idx_enrollments_section (section_id),
  CONSTRAINT fk_enrollments_student FOREIGN KEY (student_id)
    REFERENCES students(student_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  CONSTRAINT fk_enrollments_section FOREIGN KEY (section_id)
    REFERENCES sections(section_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) 


-- This is a very helpful indexes for common queries

CREATE INDEX idx_students_lastname ON students(last_name);
CREATE INDEX idx_instructors_lastname ON instructors(last_name);
CREATE INDEX idx_courses_title ON courses(title);


-- Example view: a simple transcript-like view (read-only)

DROP VIEW IF EXISTS vw_student_transcript;
CREATE VIEW vw_student_transcript AS
SELECT
  s.student_id,
  s.student_number,
  CONCAT(s.first_name, ' ', s.last_name) AS student_name,
  c.course_id,
  c.code AS course_code,
  c.title AS course_title,
  sem.year,
  sem.term,
  sec.section_id,
  e.numeric_grade,
  e.letter_grade,
  e.status AS enrollment_status
FROM enrollments e
JOIN students s ON e.student_id = s.student_id
JOIN sections sec ON e.section_id = sec.section_id
JOIN courses c ON sec.course_id = c.course_id
JOIN semesters sem ON sec.semester_id = sem.semester_id;

