CREATE DATABASE SuperDocDb;

USE SuperDocDb;

CREATE TABLE Patients(
	PatientId INT IDENTITY PRIMARY KEY,
	FirstName NVARCHAR(50) NOT NULL,
	LastName NVARCHAR(50) NOT NULL,     
	EGN VARCHAR(10) NOT NULL UNIQUE,
	Email VARCHAR(100) NOT NULL UNIQUE,
	Phone VARCHAR(20) NOT NULL,
	BirthDate DATE NOT NULL,
	Gender CHAR(1) NOT NULL
);

CREATE TABLE Doctors (
    DoctorId INT IDENTITY(1,1) PRIMARY KEY,
    FirstName NVARCHAR(50) NOT NULL,
    LastName NVARCHAR(50) NOT NULL,
    UIN VARCHAR(15) NOT NULL UNIQUE,
    Email VARCHAR(150) NOT NULL UNIQUE,
    Phone VARCHAR(20) NOT NULL,
    ExperienceYears INT NOT NULL CHECK (ExperienceYears >= 0),
    WorksWithNHIF BIT NOT NULL,
    Gender CHAR(1) NOT NULL,
    Language NVARCHAR(100) NOT NULL 
);

CREATE TABLE Specialties (
    SpecialtyId INT IDENTITY(1,1) PRIMARY KEY,
    Name NVARCHAR(100) NOT NULL UNIQUE,
    Description NVARCHAR(255) NULL
);

CREATE TABLE Clinics (
    ClinicId INT IDENTITY(1,1) PRIMARY KEY,
    Name NVARCHAR(100) NOT NULL,
    City NVARCHAR(50) NOT NULL,
    Address NVARCHAR(150) NOT NULL,
    Phone VARCHAR(20) NOT NULL,
    Type NVARCHAR(50) NOT NULL 
);

CREATE TABLE Services (
    ServiceId INT IDENTITY(1,1) PRIMARY KEY,
    Name NVARCHAR(100) NOT NULL UNIQUE,
    Price DECIMAL(10, 2) NOT NULL CHECK (Price >= 0),
    DurationMinutes INT NOT NULL CHECK (DurationMinutes > 0)
);

CREATE TABLE Doctor_Specialties (
    DoctorId INT NOT NULL,
    SpecialtyId INT NOT NULL,
    AcquiredDate DATE NOT NULL,
    PRIMARY KEY (DoctorId, SpecialtyId),
    FOREIGN KEY (DoctorId) REFERENCES Doctors(DoctorId) ON DELETE CASCADE,
    FOREIGN KEY (SpecialtyId) REFERENCES Specialties(SpecialtyId) ON DELETE CASCADE
);

CREATE TABLE Doctor_Clinics (
    DoctorId INT NOT NULL,
    ClinicId INT NOT NULL,
    RoomNumber VARCHAR(10) NULL,
    PRIMARY KEY (DoctorId, ClinicId),
    FOREIGN KEY (DoctorId) REFERENCES Doctors(DoctorId) ON DELETE CASCADE,
    FOREIGN KEY (ClinicId) REFERENCES Clinics(ClinicId) ON DELETE CASCADE
);

CREATE TABLE Appointments (
    AppointmentId INT IDENTITY(1,1) PRIMARY KEY,
    PatientId INT NOT NULL,
    DoctorId INT NOT NULL,
    ClinicId INT NOT NULL,
    ServiceId INT NOT NULL,
    StartTime DATETIME NOT NULL,
    EndTime DATETIME NOT NULL,
    Status VARCHAR(20) NOT NULL,
    Place NVARCHAR(30) NOT NULL,
    Notes NVARCHAR(500) NULL,

    CHECK (EndTime > StartTime),
    FOREIGN KEY (PatientId) REFERENCES Patients(PatientId),
    FOREIGN KEY (DoctorId) REFERENCES Doctors(DoctorId),
    FOREIGN KEY (ClinicId) REFERENCES Clinics(ClinicId),
    FOREIGN KEY (ServiceId) REFERENCES Services(ServiceId)
);

CREATE TABLE Payments (
    PaymentId INT IDENTITY(1,1) PRIMARY KEY,
    AppointmentId INT NOT NULL UNIQUE,
    Amount DECIMAL(10, 2) NOT NULL CHECK (Amount >= 0),
    PaymentDate DATETIME NOT NULL,
    PaymentMethod VARCHAR(20) NOT NULL,
    Status VARCHAR(20) NOT NULL,
    FOREIGN KEY (AppointmentId) REFERENCES Appointments(AppointmentId) ON DELETE CASCADE
);

CREATE TABLE Reviews (
    ReviewId INT IDENTITY(1,1) PRIMARY KEY,
    DoctorId INT NOT NULL,
    PatientId INT NOT NULL,
    Rating INT NOT NULL CHECK (Rating BETWEEN 1 AND 5),
    Comment NVARCHAR(1000) NULL,
    CreatedAt DATETIME NOT NULL,
    FOREIGN KEY (DoctorId) REFERENCES Doctors(DoctorId) ON DELETE CASCADE,
    FOREIGN KEY (PatientId) REFERENCES Patients(PatientId)
);


-- ФУНКЦИЯ
CREATE FUNCTION dbo.fn_GetDoctorRating (@DoctorId INT)
RETURNS DECIMAL(3, 2)
AS
BEGIN
    DECLARE @AvgRating DECIMAL(3, 2);

    SELECT @AvgRating = ISNULL(AVG(CAST(Rating AS DECIMAL(3, 2))), 0)
    FROM Reviews
    WHERE DoctorId = @DoctorId;

    RETURN @AvgRating;
END;

-- ТЕСТ
SELECT FirstName, LastName, dbo.fn_GetDoctorRating(DoctorId) AS Rating
FROM Doctors;

-- ПРОЦЕДУРА
CREATE PROCEDURE dbo.sp_BookAppointment
    @PatientId INT,
    @DoctorId INT,
    @ClinicId INT,
    @ServiceId INT,
    @StartTime DATETIME,
    @Place NVARCHAR(30),
    @Notes NVARCHAR(500) = NULL
AS
BEGIN

    DECLARE @Duration INT;
    DECLARE @EndTime DATETIME;

    SELECT @Duration = DurationMinutes
    FROM Services
    WHERE ServiceId = @ServiceId;

    IF @Duration IS NULL
    BEGIN
        THROW 50002, N'Избраната услуга не съществува!', 1;
    END

    SET @EndTime = DATEADD(MINUTE, @Duration, @StartTime);

    IF EXISTS (
        SELECT 1 FROM Appointments
        WHERE DoctorId = @DoctorId
          AND Status <> 'Cancelled'
          AND @StartTime < EndTime AND @EndTime > StartTime
    )
    BEGIN
        THROW 50001, N'Лекарят вече има записан час в този интервал!', 1;
    END

    INSERT INTO Appointments (PatientId, DoctorId, ClinicId, ServiceId, StartTime, EndTime, Status, Place, Notes)
    VALUES (@PatientId, @DoctorId, @ClinicId, @ServiceId, @StartTime, @EndTime, 'Scheduled', @Place, @Notes);
END;


-- ТЕСТ
EXEC dbo.sp_BookAppointment 
    @PatientId = 1, 
    @DoctorId = 1, 
    @ClinicId = 1, 
    @ServiceId = 1, 
    @StartTime = '2026-12-15 10:00:00', 
    @Place = N'В кабинет', 
    @Notes = N'Контролен преглед';

EXEC dbo.sp_BookAppointment 
    @PatientId = 2, 
    @DoctorId = 1, 
    @ClinicId = 1, 
    @ServiceId = 1, 
    @StartTime = '2026-12-15 10:15:00', 
    @Place = N'В кабинет';

-- ТРИГЕР
CREATE TRIGGER dbo.trg_RefundOnCancel
ON Appointments
AFTER UPDATE
AS
BEGIN
    IF UPDATE(Status)
    BEGIN
        UPDATE p
        SET p.Status = 'Refunded'
        FROM Payments p
        INNER JOIN inserted i ON p.AppointmentId = i.AppointmentId
        INNER JOIN deleted d ON i.AppointmentId = d.AppointmentId
        WHERE i.Status = 'Cancelled'
          AND d.Status <> 'Cancelled'
          AND p.Status = 'Paid';
    END
END;

UPDATE Appointments
SET Status = 'Cancelled'
WHERE AppointmentId = 24;

SELECT * FROM Payments WHERE AppointmentId = 24;