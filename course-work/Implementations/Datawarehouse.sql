CREATE DATABASE SuperDocDataWarehouse;

USE SuperDocDataWarehouse;


CREATE TABLE Dim_Date (
    DateKey INT PRIMARY KEY,
    FullDate DATE NOT NULL,
    Year INT NOT NULL,
    Quarter INT NOT NULL,
    Month INT NOT NULL,
    MonthName NVARCHAR(20) NOT NULL,
    DayOfWeek NVARCHAR(20) NOT NULL,
    IsWeekend BIT NOT NULL
);

CREATE TABLE Dim_Doctor (
    DoctorKey INT IDENTITY(1,1) PRIMARY KEY,
    DoctorId INT NOT NULL,
    FullName NVARCHAR(100) NOT NULL,
    Gender CHAR(1) NOT NULL,
    Language NVARCHAR(100) NOT NULL,
    UIN VARCHAR(15) NOT NULL,
    ExperienceYears INT NOT NULL,
    WorksWithNHIF BIT NOT NULL
);

CREATE TABLE Dim_Patient (
    PatientKey INT IDENTITY(1,1) PRIMARY KEY,
    PatientId INT NOT NULL,
    FullName NVARCHAR(100) NOT NULL,
    Gender CHAR(1) NOT NULL,
    AgeGroup VARCHAR(20) NOT NULL
);

CREATE TABLE Dim_Clinic (
    ClinicKey INT IDENTITY(1,1) PRIMARY KEY,
    ClinicId INT NOT NULL,
    Name NVARCHAR(100) NOT NULL,
    City NVARCHAR(50) NOT NULL,
    Address NVARCHAR(150) NOT NULL,
    Type NVARCHAR(50) NOT NULL
);

CREATE TABLE Dim_Specialty (
    SpecialtyKey INT IDENTITY(1,1) PRIMARY KEY,
    SpecialtyId INT NOT NULL,
    Name NVARCHAR(100) NOT NULL
);

CREATE TABLE Dim_Service (
    ServiceKey INT IDENTITY(1,1) PRIMARY KEY,
    ServiceId INT NOT NULL,
    Name NVARCHAR(100) NOT NULL,
    Price DECIMAL(10, 2) NOT NULL,
    DurationMinutes INT NOT NULL
);

CREATE TABLE Fact_Appointments (
    AppointmentFactKey INT IDENTITY(1,1) PRIMARY KEY,
    DateKey INT NOT NULL,
    DoctorKey INT NOT NULL,
    PatientKey INT NOT NULL,
    ClinicKey INT NOT NULL,
    SpecialtyKey INT NOT NULL,
    ServiceKey INT NOT NULL,
    Status VARCHAR(20) NOT NULL,
    Place NVARCHAR(30) NOT NULL,
    DurationMinutes INT NOT NULL,
    FOREIGN KEY (DateKey) REFERENCES Dim_Date(DateKey),
    FOREIGN KEY (DoctorKey) REFERENCES Dim_Doctor(DoctorKey),
    FOREIGN KEY (PatientKey) REFERENCES Dim_Patient(PatientKey),
    FOREIGN KEY (ClinicKey) REFERENCES Dim_Clinic(ClinicKey),
    FOREIGN KEY (SpecialtyKey) REFERENCES Dim_Specialty(SpecialtyKey),
    FOREIGN KEY (ServiceKey) REFERENCES Dim_Service(ServiceKey)
);

CREATE TABLE Fact_Payments (
    PaymentFactKey INT IDENTITY(1,1) PRIMARY KEY,
    DateKey INT NOT NULL,
    DoctorKey INT NOT NULL,
    PatientKey INT NOT NULL,
    ClinicKey INT NOT NULL,
    ServiceKey INT NOT NULL,
    PaymentMethod VARCHAR(20) NOT NULL,
    PaymentStatus VARCHAR(20) NOT NULL,
    PaidAmount DECIMAL(10, 2) NOT NULL,
    FOREIGN KEY (DateKey) REFERENCES Dim_Date(DateKey),
    FOREIGN KEY (DoctorKey) REFERENCES Dim_Doctor(DoctorKey),
    FOREIGN KEY (PatientKey) REFERENCES Dim_Patient(PatientKey),
    FOREIGN KEY (ClinicKey) REFERENCES Dim_Clinic(ClinicKey),
    FOREIGN KEY (ServiceKey) REFERENCES Dim_Service(ServiceKey)
);

CREATE TABLE Fact_Reviews (
    ReviewFactKey INT IDENTITY(1,1) PRIMARY KEY,
    DateKey INT NOT NULL,
    DoctorKey INT NOT NULL,
    PatientKey INT NOT NULL,
    SpecialtyKey INT NOT NULL,
    RatingScore INT NOT NULL,
    FOREIGN KEY (DateKey) REFERENCES Dim_Date(DateKey),
    FOREIGN KEY (DoctorKey) REFERENCES Dim_Doctor(DoctorKey),
    FOREIGN KEY (PatientKey) REFERENCES Dim_Patient(PatientKey),
    FOREIGN KEY (SpecialtyKey) REFERENCES Dim_Specialty(SpecialtyKey)
);
GO

INSERT INTO Dim_Doctor (DoctorId, FullName, Gender, Language, UIN, ExperienceYears, WorksWithNHIF)
SELECT 
    DoctorId,
    CONCAT(N'Д-р ', FirstName, N' ', LastName),
    Gender,
    Language,
    UIN,
    ExperienceYears,
    WorksWithNHIF
FROM SuperDocDb.dbo.Doctors;

INSERT INTO Dim_Patient (PatientId, FullName, Gender, AgeGroup)
SELECT 
    PatientId,
    CONCAT(FirstName, N' ', LastName),
    Gender,
    CASE 
        WHEN DATEDIFF(YEAR, BirthDate, '2026-12-02') <= 18 THEN '0-18'
        WHEN DATEDIFF(YEAR, BirthDate, '2026-12-02') BETWEEN 19 AND 35 THEN '19-35'
        WHEN DATEDIFF(YEAR, BirthDate, '2026-12-02') BETWEEN 36 AND 60 THEN '36-60'
        ELSE '60+'
    END
FROM SuperDocDb.dbo.Patients;

INSERT INTO Dim_Clinic (ClinicId, Name, City, Address, Type)
SELECT ClinicId, Name, City, Address, Type
FROM SuperDocDb.dbo.Clinics;

INSERT INTO Dim_Specialty (SpecialtyId, Name)
SELECT SpecialtyId, Name
FROM SuperDocDb.dbo.Specialties;

INSERT INTO Dim_Service (ServiceId, Name, Price, DurationMinutes)
SELECT ServiceId, Name, Price, DurationMinutes
FROM SuperDocDb.dbo.Services;

WITH CalendarDates AS (
    SELECT CAST('2026-01-01' AS DATE) AS FullDate
    UNION ALL
    SELECT DATEADD(DAY, 1, FullDate)
    FROM CalendarDates
    WHERE FullDate < '2026-12-31'
)
INSERT INTO Dim_Date (DateKey, FullDate, Year, Quarter, Month, MonthName, DayOfWeek, IsWeekend)
SELECT 
    CAST(FORMAT(FullDate, 'yyyyMMdd') AS INT),
    FullDate,
    YEAR(FullDate),
    DATEPART(QUARTER, FullDate),
    MONTH(FullDate),
    CASE MONTH(FullDate)
        WHEN 1 THEN N'Януари' WHEN 2 THEN N'Февруари' WHEN 3 THEN N'Март'
        WHEN 4 THEN N'Април' WHEN 5 THEN N'Май' WHEN 6 THEN N'Юни'
        WHEN 7 THEN N'Юли' WHEN 8 THEN N'Август' WHEN 9 THEN N'Септември'
        WHEN 10 THEN N'Октомври' WHEN 11 THEN N'Ноември' WHEN 12 THEN N'Декември'
    END,
    CASE DATEPART(WEEKDAY, FullDate)
        WHEN 1 THEN N'Неделя' WHEN 2 THEN N'Понеделник' WHEN 3 THEN N'Вторник'
        WHEN 4 THEN N'Сряда' WHEN 5 THEN N'Четвъртък' WHEN 6 THEN N'Петък'
        WHEN 7 THEN N'Събота'
    END,
    CASE WHEN DATEPART(WEEKDAY, FullDate) IN (1, 7) THEN 1 ELSE 0 END
FROM CalendarDates
OPTION (MAXRECURSION 366);


WITH PrimarySpecialty AS (
    SELECT DoctorId, MIN(SpecialtyId) AS SpecialtyId
    FROM SuperDocDb.dbo.Doctor_Specialties
    GROUP BY DoctorId
)
INSERT INTO Fact_Appointments (DateKey, DoctorKey, PatientKey, ClinicKey, SpecialtyKey, ServiceKey, Status, Place, DurationMinutes)
SELECT 
    CAST(FORMAT(a.StartTime, 'yyyyMMdd') AS INT),
    dd.DoctorKey,
    dp.PatientKey,
    dc.ClinicKey,
    dsp.SpecialtyKey,
    dsv.ServiceKey,
    a.Status,
    a.Place,
    DATEDIFF(MINUTE, a.StartTime, a.EndTime)
FROM SuperDocDb.dbo.Appointments a
JOIN Dim_Doctor dd ON a.DoctorId = dd.DoctorId
JOIN Dim_Patient dp ON a.PatientId = dp.PatientId
JOIN Dim_Clinic dc ON a.ClinicId = dc.ClinicId
JOIN PrimarySpecialty ps ON a.DoctorId = ps.DoctorId
JOIN Dim_Specialty dsp ON ps.SpecialtyId = dsp.SpecialtyId
JOIN Dim_Service dsv ON a.ServiceId = dsv.ServiceId;

INSERT INTO Fact_Payments (DateKey, DoctorKey, PatientKey, ClinicKey, ServiceKey, PaymentMethod, PaymentStatus, PaidAmount)
SELECT 
    CAST(FORMAT(p.PaymentDate, 'yyyyMMdd') AS INT),
    dd.DoctorKey,
    dp.PatientKey,
    dc.ClinicKey,
    dsv.ServiceKey,
    p.PaymentMethod,
    p.Status,
    p.Amount
FROM SuperDocDb.dbo.Payments p
JOIN SuperDocDb.dbo.Appointments a ON p.AppointmentId = a.AppointmentId
JOIN Dim_Doctor dd ON a.DoctorId = dd.DoctorId
JOIN Dim_Patient dp ON a.PatientId = dp.PatientId
JOIN Dim_Clinic dc ON a.ClinicId = dc.ClinicId
JOIN Dim_Service dsv ON a.ServiceId = dsv.ServiceId;

WITH PrimarySpecialty AS (
    SELECT DoctorId, MIN(SpecialtyId) AS SpecialtyId
    FROM SuperDocDb.dbo.Doctor_Specialties
    GROUP BY DoctorId
)
INSERT INTO Fact_Reviews (DateKey, DoctorKey, PatientKey, SpecialtyKey, RatingScore)
SELECT 
    CAST(FORMAT(r.CreatedAt, 'yyyyMMdd') AS INT),
    dd.DoctorKey,
    dp.PatientKey,
    dsp.SpecialtyKey,
    r.Rating
FROM SuperDocDb.dbo.Reviews r
JOIN Dim_Doctor dd ON r.DoctorId = dd.DoctorId
JOIN Dim_Patient dp ON r.PatientId = dp.PatientId
JOIN PrimarySpecialty ps ON r.DoctorId = ps.DoctorId
JOIN Dim_Specialty dsp ON ps.SpecialtyId = dsp.SpecialtyId;


