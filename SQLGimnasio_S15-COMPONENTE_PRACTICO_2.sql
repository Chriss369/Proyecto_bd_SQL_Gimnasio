-----------------------------------------------------------------------------------------------------------------------------------------------------------
-----------------------------------------------------------------------------------------------------------------------------------------------------------
------------------------------------------------------S15-COMPONENTE PRÁCTICO_2----------------------------------------------------------------------------
-----------------------------------------------------------------------------------------------------------------------------------------------------------
-----------------------------------------------------------------------------------------------------------------------------------------------------------
use GIMNASIO
--Procedimientos almacenados
--Tiene al menos 3 procedimientos almacenados para insertar y/o actualizar con criterios de parámetros de salida, 
--de búsqueda de registro existentes, de filtros de alguna búsqueda
--Procedimiento 1: Registrar nuevo cliente 
	CREATE OR ALTER PROCEDURE RegistrarCliente
		@Nombre VARCHAR(100),
		@Apellido VARCHAR(100),
		@FechaNacimiento DATE,
		@Email VARCHAR(100),
		@Telefono VARCHAR(20),
		@ClienteId INT OUTPUT,
		@Mensaje VARCHAR(200) OUTPUT
	AS
	BEGIN
		-- Verificar si el email ya existe
		IF EXISTS (SELECT 1 FROM Clientes WHERE Email = @Email)
		BEGIN
			SET @ClienteId = -1;
			SET @Mensaje = 'Error: Ya existe un cliente con este email.';
			RETURN;
		END
    
		-- Insertar el nuevo cliente (dejando que SQL Server asigne el ID automáticamente)
		INSERT INTO Clientes (Nombre, Apellido, FechaNacimiento, Email, Telefono, FechaRegistro)
		VALUES (@Nombre, @Apellido, @FechaNacimiento, @Email, @Telefono, GETDATE());
    
		-- Obtener el ID generado
		SET @ClienteId = SCOPE_IDENTITY();
		SET @Mensaje = 'Cliente registrado exitosamente. ID: ' + CAST(@ClienteId AS VARCHAR);
	END
	GO

	-- Ejemplo de uso del procedimiento corregido
	DECLARE @IdCliente INT, @Mensaje VARCHAR(200);
	EXEC RegistrarCliente 
		'Juan', 'Pérez', '1990-05-15', 'p66@email.com', '5551234567', 
		@IdCliente OUTPUT, @Mensaje OUTPUT;
	PRINT @Mensaje;
	GO

	select * from Clientes
--Procedimiento 2: Actualizar membresía de cliente con verificación
CREATE OR ALTER PROCEDURE ActualizarMembresiaCliente
    @ClienteId INT,
    @MembresiaId INT,
    @FechaPago DATE = NULL,
    @Monto DECIMAL(10,2) = NULL,
    @FilasAfectadas INT OUTPUT
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Clientes WHERE ClienteId = @ClienteId)
    BEGIN
        SET @FilasAfectadas = 0;
        PRINT 'Error: Cliente no existe.';
        RETURN;
    END
    
    IF NOT EXISTS (SELECT 1 FROM Membresias WHERE MembresiaId = @MembresiaId)
    BEGIN
        SET @FilasAfectadas = 0;
        PRINT 'Error: Membresía no existe.';
        RETURN;
    END
    
    IF @FechaPago IS NULL
        SET @FechaPago = GETDATE();
    
    IF @Monto IS NULL
        SELECT @Monto = Precio FROM Membresias WHERE MembresiaId = @MembresiaId;
    
    INSERT INTO Pagos (ClienteId, MembresiaId, FechaPago, Monto)
    VALUES (@ClienteId, @MembresiaId, @FechaPago, @Monto);
    
    SET @FilasAfectadas = @@ROWCOUNT;
END
GO
-- Ejemplo de uso:
DECLARE @Resultado INT;
EXEC ActualizarMembresiaCliente 7, 5, DEFAULT, DEFAULT, @Resultado OUTPUT;
PRINT 'Filas afectadas: ' + CAST(@Resultado AS VARCHAR);
GO

select * from Membresias
select * from Pagos


--Procedimiento 3: Registrar asistencia a clase con validaciones
CREATE OR ALTER PROCEDURE RegistrarAsistencia
    @ClienteId INT,
    @ClaseId INT,
    @Fecha DATE = NULL,
    @AsistenciaRegistrada BIT OUTPUT
AS
BEGIN
    -- Establecer fecha por defecto si no se proporciona
    IF @Fecha IS NULL
        SET @Fecha = CONVERT(DATE, GETDATE());
    -- Verificar si el cliente existe
    IF NOT EXISTS (SELECT 1 FROM Clientes WHERE ClienteId = @ClienteId)
    BEGIN
        SET @AsistenciaRegistrada = 0;
        PRINT 'Error: Cliente no existe.';
        RETURN;
    END
    -- Verificar si la clase existe
    IF NOT EXISTS (SELECT 1 FROM Clases WHERE ClaseId = @ClaseId)
    BEGIN
        SET @AsistenciaRegistrada = 0;
        PRINT 'Error: Clase no existe.';
        RETURN;
    END
    -- Verificar si el cliente ya está registrado en esta clase en la misma fecha (comparación segura)
    IF EXISTS (SELECT 1 FROM Asistencia 
               WHERE ClienteId = @ClienteId 
               AND ClaseId = @ClaseId 
               AND CONVERT(DATE, Fecha) = CONVERT(DATE, @Fecha))
    BEGIN
        SET @AsistenciaRegistrada = 0;
        PRINT 'Error: El cliente ya está registrado en esta clase para la fecha ' + CONVERT(VARCHAR, @Fecha, 103);
        RETURN;
    END
    
    -- Registrar la asistencia
    INSERT INTO Asistencia (ClienteId, ClaseId, Fecha)
    VALUES (@ClienteId, @ClaseId, @Fecha);
    
    SET @AsistenciaRegistrada = 1;
    PRINT 'Asistencia registrada correctamente para la fecha ' + CONVERT(VARCHAR, @Fecha, 103);
END

DECLARE @Resultado BIT;
EXEC RegistrarAsistencia 1, 1, '2023-8-20', @Resultado OUTPUT;
PRINT CASE WHEN @Resultado = 1 THEN 'Éxito' ELSE 'Fallo' END;

select * from Asistencia

-----------------------------------------------------------------------------------------------------------------------------
--Cursores
--Tiene el código de 3 cursores para que en cada uno de ellos, 
--se inserten datos en una de las tablas transaccionales, con múltiples registros, 
--con datos aleatorios de las tablas fuertes, fechas aleatorias o datos numéricos al azar

--Cursor 1: insertar pagos
DECLARE @clienteid INT, @membresiaid INT, @fechapago DATE, @monto DECIMAL(10,2);

DECLARE pagos_cursor CURSOR FOR 
    SELECT TOP 5 clienteid FROM Clientes ORDER BY NEWID();

OPEN pagos_cursor;
FETCH NEXT FROM pagos_cursor INTO @clienteid;

WHILE @@FETCH_STATUS = 0
BEGIN
    SET @membresiaid = (SELECT TOP 1 MembresiaId FROM Membresias ORDER BY NEWID());
    SET @monto = (SELECT Precio FROM Membresias WHERE MembresiaId = @membresiaid);
    SET @fechapago = DATEADD(DAY, RAND() * DATEDIFF(DAY, '2024-01-01', GETDATE()), '2024-01-01');

    INSERT INTO Pagos (ClienteId, MembresiaId, FechaPago, Monto)
    VALUES (@clienteid, @membresiaid, @fechapago, @monto);

    FETCH NEXT FROM pagos_cursor INTO @clienteid;
END

CLOSE pagos_cursor;
DEALLOCATE pagos_cursor;

SELECT TOP 5 
    p.PagoId, 
    c.Nombre + ' ' + c.Apellido AS Cliente,
    m.Tipo AS Membresia,
    p.FechaPago, 
    p.Monto
FROM Pagos p
JOIN Clientes c ON p.ClienteId = c.ClienteId
JOIN Membresias m ON p.MembresiaId = m.MembresiaId
ORDER BY p.PagoId DESC;

--Cursor 2: Asistencia
DECLARE @clienteid INT, @claseid INT, @fecha DATE, @counter INT;

DECLARE asistencia_cursor CURSOR FOR 
    SELECT TOP 5 clienteid FROM Clientes ORDER BY NEWID();

OPEN asistencia_cursor;
FETCH NEXT FROM asistencia_cursor INTO @clienteid;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @counter = 1 + FLOOR(RAND() * 5); -- asistencias entre 1 y 5

    WHILE @counter > 0
    BEGIN
        SET @claseid = (SELECT TOP 1 ClaseId FROM Clases ORDER BY NEWID());
        SET @fecha = DATEADD(DAY, RAND() * 180, '2025-01-01');

        INSERT INTO Asistencia (ClienteId, ClaseId, Fecha)
        VALUES (@clienteid, @claseid, @fecha);

        SET @counter = @counter - 1;
    END
    FETCH NEXT FROM asistencia_cursor INTO @clienteid;
END
CLOSE asistencia_cursor;
DEALLOCATE asistencia_cursor;

SELECT TOP 5
    a.AsistenciaId,
    c.Nombre + ' ' + c.Apellido AS Cliente,
    cl.Nombre AS Clase,
    a.Fecha
FROM Asistencia a
JOIN Clientes c ON a.ClienteId = c.ClienteId
JOIN Clases cl ON a.ClaseId = cl.ClaseId
ORDER BY a.AsistenciaId DESC;

--Cursor 3: Clases aleatorias
DECLARE @instructorid INT, @nombre VARCHAR(100), @diasemana VARCHAR(30), @horainicio INT, @counter INT;
DECLARE clase_cursor CURSOR FOR 
    SELECT TOP 5 InstructorId FROM Instructores ORDER BY NEWID();
OPEN clase_cursor;
FETCH NEXT FROM clase_cursor INTO @instructorid;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @counter = 1 + FLOOR(RAND() * 3); -- cada instructor da entre 1 y 3 clases

    WHILE @counter > 0
    BEGIN
        SET @nombre = 'Clase ' + CHAR(65 + ABS(CHECKSUM(NEWID()) % 26));
        SET @diasemana = CHOOSE(1 + ABS(CHECKSUM(NEWID()) % 7),
                                'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo');
        SET @horainicio = 6 + ABS(CHECKSUM(NEWID()) % 15); -- entre 6 y 20 horas

        INSERT INTO Clases (Nombre, InstructorId, DiaSemana, HoraInicio)
        VALUES (@nombre, @instructorid, @diasemana, @horainicio);

        SET @counter = @counter - 1;
    END
    FETCH NEXT FROM clase_cursor INTO @instructorid;
END
CLOSE clase_cursor;
DEALLOCATE clase_cursor;
SELECT TOP 3
    c.ClaseId,
    c.Nombre AS NombreClase,
    c.DiaSemana,
    c.HoraInicio,
    e.Nombre + ' ' + e.Apellido AS Instructor
FROM Clases c
JOIN Instructores i ON c.InstructorId = i.InstructorId
JOIN Empleados e ON i.EmpleadoId = e.EmpleadoId
ORDER BY c.ClaseId DESC;

--------------------------------------------------------------------------------------------------------------------------
--Tablas de auditoría y triggers
--Tiene creadas tablas de auditoría para las tablas fuertes y tiene creados los códigos de los triggers 
--para cada una de estas tablas para registrar la auditoría en cada acción del CRUD que se realicen en las tablas fuertes

---Auditoria para clientes
CREATE TABLE auditoria_clientes (
    auditoriaid INT IDENTITY(1,1) PRIMARY KEY,
    operacion VARCHAR(10),
    clienteid INT,
    nombre VARCHAR(100),
    apellido VARCHAR(100),
    fechanacimiento DATE,
    email VARCHAR(100),
    telefono VARCHAR(20),
    fecharegistro DATE,
    fechaaccion DATETIME DEFAULT GETDATE(),
    usuario VARCHAR(100) DEFAULT SYSTEM_USER
);

GO
-- Trigger para INSERT
CREATE TRIGGER trg_clientes_insert
ON Clientes
AFTER INSERT
AS
BEGIN
    INSERT INTO auditoria_clientes (operacion, clienteid, nombre, apellido, fechanacimiento, email, telefono, fecharegistro)
    SELECT 'INSERT', ClienteId, Nombre, Apellido, FechaNacimiento, Email, Telefono, FechaRegistro
    FROM inserted;
END;

GO
-- Trigger para UPDATE
CREATE TRIGGER trg_clientes_update
ON Clientes
AFTER UPDATE
AS
BEGIN
    INSERT INTO auditoria_clientes (operacion, clienteid, nombre, apellido, fechanacimiento, email, telefono, fecharegistro)
    SELECT 'UPDATE', ClienteId, Nombre, Apellido, FechaNacimiento, Email, Telefono, FechaRegistro
    FROM inserted;
END;

GO
-- Trigger para DELETE
CREATE TRIGGER trg_clientes_delete
ON Clientes
AFTER DELETE
AS
BEGIN
    INSERT INTO auditoria_clientes (operacion, clienteid, nombre, apellido, fechanacimiento, email, telefono, fecharegistro)
    SELECT 'DELETE', ClienteId, Nombre, Apellido, FechaNacimiento, Email, Telefono, FechaRegistro
    FROM deleted;
END;


INSERT INTO Clientes (Nombre, Apellido, FechaNacimiento, Email, Telefono, FechaRegistro)
VALUES ('moises', 'DobleA', '2050-05-31', 'ANUEL@email.com', '55533367', GETDATE());

UPDATE Clientes SET Telefono = '09632037773' WHERE ClienteId = 1;

DELETE FROM Clientes WHERE ClienteId = 32;

SELECT * FROM auditoria_clientes ORDER BY fechaaccion DESC;	

SELECT * FROM auditoria_clientes;
select * from Clientes


-----------------------------------------------
-----------------------------------------------
-----------auditoría para empleados------------
------------------------------------------------
CREATE TABLE auditoria_empleados (
    auditoriaid INT IDENTITY(1,1) PRIMARY KEY,
    operacion VARCHAR(10),
    empleadoid INT,
    nombre VARCHAR(100),
    apellido VARCHAR(100),
    rol VARCHAR(50),
    fechacontratacion DATE,
    fechaaccion DATETIME DEFAULT GETDATE(),
    usuario VARCHAR(100) DEFAULT SYSTEM_USER
);
GO

--Trigger para INSERT
CREATE TRIGGER trg_empleados_insert
ON Empleados
AFTER INSERT
AS
BEGIN
    INSERT INTO auditoria_empleados (operacion, empleadoid, nombre, apellido, rol, fechacontratacion)
    SELECT 'INSERT', EmpleadoId, Nombre, Apellido, Rol, FechaContratacion
    FROM inserted;
END;
GO

-- Trigger para UPDATE
CREATE TRIGGER trg_empleados_update
ON Empleados
AFTER UPDATE
AS
BEGIN
    INSERT INTO auditoria_empleados (operacion, empleadoid, nombre, apellido, rol, fechacontratacion)
    SELECT 'UPDATE', EmpleadoId, Nombre, Apellido, Rol, FechaContratacion
    FROM inserted;
END;
GO

-- Trigger para DELETE
CREATE TRIGGER trg_empleados_delete
ON Empleados
AFTER DELETE
AS
BEGIN
    INSERT INTO auditoria_empleados (operacion, empleadoid, nombre, apellido, rol, fechacontratacion)
    SELECT 'DELETE', EmpleadoId, Nombre, Apellido, Rol, FechaContratacion
    FROM deleted;
END;
GO


INSERT INTO Empleados (Nombre, Apellido, Rol, FechaContratacion)
VALUES ('Carlos', 'Gómez', 'Entrenador Boxeo', '2023-01-15');

UPDATE Empleados SET Rol = 'Entrenador Boxeo' WHERE EmpleadoId =5 ;

DELETE FROM Empleados WHERE EmpleadoId = 5;

SELECT * FROM auditoria_empleados ORDER BY fechaaccion DESC;

SELECT * FROM auditoria_empleados



-------------------------------------------------------
------------auditoría para Clases----------------------
-------------------------------------------------------
CREATE TABLE auditoria_clases (
    auditoriaid INT IDENTITY(1,1) PRIMARY KEY,
    operacion VARCHAR(10),
    claseid INT,
    nombre VARCHAR(100),
    instructorid INT,
    diasemana VARCHAR(30),
    horainicio INT,
    fechaaccion DATETIME DEFAULT GETDATE(),
    usuario VARCHAR(100) DEFAULT SYSTEM_USER
);
GO

--Creamos la tabla de auditoría para Asistencia (si no existe)
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'auditoria_asistencia')
BEGIN
    CREATE TABLE auditoria_asistencia (
        auditoriaid INT IDENTITY(1,1) PRIMARY KEY,
        operacion VARCHAR(20),
        asistenciaid INT,
        claseid INT,
        clienteid INT,
        fecha DATE,
        asistio BIT,
        fechaaccion DATETIME DEFAULT GETDATE(),
        usuario VARCHAR(100) DEFAULT SYSTEM_USER
    );
END
GO

--Trigger para INSERT en Clases
CREATE TRIGGER trg_clases_insert
ON Clases
AFTER INSERT
AS
BEGIN
    INSERT INTO auditoria_clases (operacion, claseid, nombre, instructorid, diasemana, horainicio)
    SELECT 'INSERT', ClaseId, Nombre, InstructorId, DiaSemana, HoraInicio
    FROM inserted;
END;
GO

--Trigger para UPDATE en Clases
CREATE TRIGGER trg_clases_update
ON Clases
AFTER UPDATE
AS
BEGIN
    INSERT INTO auditoria_clases (operacion, claseid, nombre, instructorid, diasemana, horainicio)
    SELECT 'UPDATE', ClaseId, Nombre, InstructorId, DiaSemana, HoraInicio
    FROM inserted;
END;
GO

-- Trigger para DELETE en Clase
CREATE TRIGGER trg_clases_delete
ON Clases
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRY
        BEGIN TRANSACTION;
        
        -- Registrar en auditoría las asistencias que se eliminarán
        INSERT INTO auditoria_asistencia (operacion, asistenciaid, claseid, clienteid, fecha, asistio)
        SELECT 'DELETE-CLASE', a.AsistenciaId, a.ClaseId, a.ClienteId, a.Fecha, a.AsistenciaId
        FROM Asistencia a
        INNER JOIN deleted d ON a.ClaseId = d.ClaseId;
        
        -- Eliminar los registros de asistencia relacionados
        DELETE FROM Asistencia WHERE ClaseId IN (SELECT ClaseId FROM deleted);
        
        -- Registrar la eliminación de la clase en auditoría
        INSERT INTO auditoria_clases (operacion, claseid, nombre, instructorid, diasemana, horainicio)
        SELECT 'DELETE', d.ClaseId, d.Nombre, d.InstructorId, d.DiaSemana, d.HoraInicio
        FROM deleted d;
        
        -- Finalmente eliminar la clase
        DELETE FROM Clases WHERE ClaseId IN (SELECT ClaseId FROM deleted);
        
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
            
        DECLARE @ErrorMessage NVARCHAR(4000) = ERROR_MESSAGE();
        DECLARE @ErrorSeverity INT = ERROR_SEVERITY();
        DECLARE @ErrorState INT = ERROR_STATE();
        
        RAISERROR(@ErrorMessage, @ErrorSeverity, @ErrorState);
    END CATCH;
END;
GO

INSERT INTO Clases (Nombre, InstructorId, DiaSemana, HoraInicio)
VALUES ('Zumba ', 2, 'domingo', 1800);

UPDATE Clases SET HoraInicio = 1800 WHERE Nombre = 'Zumba ';

DELETE FROM Clases WHERE ClaseId = 4;

-- Ver auditoría de clases
SELECT * FROM auditoria_clases ORDER BY fechaaccion DESC;

---------------------------------------------------------------------------------------------------
--Usuarios y seguridad
--Tiene creado los códigos de inicios de sesión y usuarios para que tenga el 1ro el acceso total,
--el 2do sólo acceso de lectura y el 3ro. sólo para grabar y consultar para 3 tablas fuertes
USE master;
GO

-- Usuario 1: acceso total
CREATE LOGIN usuario1 WITH PASSWORD = 'hola123';
-- Usuario 2: solo lectura
CREATE LOGIN usuario2 WITH PASSWORD = 'hola123';
-- Usuario 3: puede insertar y consultar 3 tablas
CREATE LOGIN usuario3 WITH PASSWORD = 'hola123';
GO

-- Asociar los logins a la base de datos
USE GIMNASIO;
GO

-- Asociar logins con usuarios 
CREATE USER usuario1 FOR LOGIN usuario1;
CREATE USER usuario2 FOR LOGIN usuario2;
CREATE USER usuario3 FOR LOGIN usuario3;
GO



-- Permisos totales en 3 tablas fuerte
GRANT SELECT, INSERT, UPDATE, DELETE ON Empleados TO usuario1;
GRANT SELECT, INSERT, UPDATE, DELETE ON Membresias TO usuario1;
GRANT SELECT, INSERT, UPDATE, DELETE ON Clientes TO usuario1;
GO

-- INSERT: Agregar un nuevo cliente
INSERT INTO Clientes(Nombre, Apellido, FechaNacimiento, Email, Telefono, FechaRegistro)
VALUES ( 'Juan ', 'Perez', '2003-01-23', '@luis', '2122664855','2025-06-29');
GO

-- UPDATE: Modificar el nombre de un cliente
UPDATE Clientes SET Nombre = 'Juan Pedro' WHERE ClienteId = 34;
GO

-- DELETE: Eliminar un cliente
DELETE FROM Clientes WHERE ClienteId = 34;
GO

-- Usuario 2: solo lectura
-- Solo lectura en tablas fuertes
GRANT SELECT ON Empleados TO usuario2;
GRANT SELECT ON Membresias TO usuario2;
GRANT SELECT ON Clientes TO usuario2;
GO

DENY INSERT, UPDATE, DELETE ON Empleados TO usuario2;
DENY INSERT, UPDATE, DELETE ON Membresias TO usuario2;
DENY INSERT, UPDATE, DELETE ON Clientes TO usuario2;
GO

-- Prueba de inserción
INSERT INTO Clientes(Nombre, Apellido, FechaNacimiento, Email, Telefono, FechaRegistro)
VALUES ( 'Juan ', 'Perez', '2003-01-23', '@luis', '2122664855','2025-06-29');
GO

-- Usuario 3: puede INSERT y SELECT solo en 3 tablas fuertes
GRANT SELECT, INSERT ON Empleados TO usuario3;
GRANT SELECT, INSERT ON Membresias TO usuario3;
GRANT SELECT, INSERT ON Clientes TO usuario3;
GO

-- DENEGAR UPDATE Y DELETE 
DENY UPDATE, DELETE ON Empleados TO usuario3;
DENY UPDATE, DELETE ON Membresias TO usuario3;
DENY UPDATE, DELETE ON Clientes TO usuario3;
GO

select * from Membresias
-- INSERT: Agregar un nueva membresia
INSERT INTO Membresias(MembresiaId, Tipo, Precio,DuracionDias)
VALUES (25, 'Estudiantil', 'Mensual', '20.00', '30');
GO

-- UPDATE no permitido (debe fallar) 
UPDATE Clientes SET NOMBRE = 'ERROR' WHERE ClienteId = 35;
GO