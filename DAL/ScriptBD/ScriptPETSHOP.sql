/* =====================================================================
   PETSHOP - Script de base de datos (SQL Server / SQL Server Express)

   COMO USARLO
     * SSMS:    abrir este archivo y presionar "Ejecutar" (F5).
     * sqlcmd:  sqlcmd -S localhost\SQLEXPRESS -E -b -i ScriptPETSHOP.sql

   QUE HACE
     1. Elimina la base PETSHOP si ya existia y la crea de nuevo, vacia,
        en la carpeta de datos por defecto de la instancia (no depende de
        ninguna ruta del equipo).
     2. Crea las tablas, restricciones y stored procedures que usa el programa.
     3. Carga los datos tal como estaban en la base al momento de generar
        este script (usuarios, productos, pedidos y bitacora), con sus
        digitos verificadores (DVH/DVV) ya calculados y consistentes.
     4. Crea en la base master el procedimiento sp_RestaurarBaseDatos
        (lo usa la pantalla de Backup / Restore).

   ATENCION: al ser un script de instalacion, si PETSHOP existe se BORRA.
             Si tiene datos que quiere conservar, haga un backup antes.

   USUARIOS (las claves se guardan hasheadas con SHA-256)
     axel (ADMIN, clave: axel) | Barbie (WEBMASTER, clave: barbie) | PRUEBA1 (USUARIO)
   ===================================================================== */

SET NOCOUNT ON;
GO

USE [master];
GO

/* ---------------------------------------------------------------------
   1) Base de datos
   --------------------------------------------------------------------- */
IF DB_ID(N'PETSHOP') IS NOT NULL
BEGIN
    ALTER DATABASE [PETSHOP] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE [PETSHOP];
END
GO

CREATE DATABASE [PETSHOP];
GO

ALTER DATABASE [PETSHOP] SET RECOVERY SIMPLE;
GO

USE [PETSHOP];
GO

/* ---------------------------------------------------------------------
   2) Tablas
   --------------------------------------------------------------------- */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE TABLE [dbo].[USUARIO](
    [Id]                INT IDENTITY(1,1) NOT NULL,
    [Nombre]            NVARCHAR(50)  NOT NULL,
    [Password]          NVARCHAR(128) NOT NULL,
    [Permiso]           NVARCHAR(50)  NOT NULL,
    [Email]             NVARCHAR(100) NULL,
    [Telefono]          NVARCHAR(50)  NULL,
    [DigitoVerificador] VARCHAR(255)  NULL,
    CONSTRAINT [PK_USUARIO] PRIMARY KEY CLUSTERED ([Id] ASC),
    CONSTRAINT [UQ_USUARIO_Nombre] UNIQUE NONCLUSTERED ([Nombre] ASC)
);
GO

CREATE TABLE [dbo].[PRODUCTO](
    [Id]          INT IDENTITY(1,1) NOT NULL,
    [Nombre]      NVARCHAR(100)  NOT NULL,
    [Tipo]        NVARCHAR(50)   NOT NULL,
    [Precio]      DECIMAL(18, 2) NOT NULL,
    [StockActual] INT            NOT NULL,
    [StockMinimo] INT            NOT NULL,
    [DVH]         VARCHAR(MAX)   NULL,
    CONSTRAINT [PK_PRODUCTO] PRIMARY KEY CLUSTERED ([Id] ASC)
);
GO

CREATE TABLE [dbo].[PEDIDO](
    [Id]         INT IDENTITY(1,1) NOT NULL,
    [Fecha]      DATETIME       NOT NULL CONSTRAINT [DF_PEDIDO_Fecha]  DEFAULT (GETDATE()),
    [IdUsuario]  INT            NOT NULL,
    [MontoTotal] DECIMAL(18, 2) NOT NULL,
    [Estado]     NVARCHAR(30)   NOT NULL CONSTRAINT [DF_PEDIDO_Estado] DEFAULT (N'Confirmado'),
    [DVH]        VARCHAR(MAX)   NULL,
    CONSTRAINT [PK_PEDIDO] PRIMARY KEY CLUSTERED ([Id] ASC),
    CONSTRAINT [FK_PEDIDO_USUARIO] FOREIGN KEY ([IdUsuario]) REFERENCES [dbo].[USUARIO]([Id])
);
GO

CREATE TABLE [dbo].[DETALLE_PEDIDO](
    [Id]         INT IDENTITY(1,1) NOT NULL,
    [IdPedido]   INT            NOT NULL,
    [IdProducto] INT            NOT NULL,
    [Cantidad]   INT            NOT NULL,
    [Subtotal]   DECIMAL(18, 2) NOT NULL,
    CONSTRAINT [PK_DETALLE_PEDIDO] PRIMARY KEY CLUSTERED ([Id] ASC),
    CONSTRAINT [FK_DETALLE_PEDIDO_PEDIDO]   FOREIGN KEY ([IdPedido])   REFERENCES [dbo].[PEDIDO]([Id]),
    CONSTRAINT [FK_DETALLE_PEDIDO_PRODUCTO] FOREIGN KEY ([IdProducto]) REFERENCES [dbo].[PRODUCTO]([Id])
);
GO

CREATE TABLE [dbo].[BITACORA](
    [Id]            INT IDENTITY(1,1) NOT NULL,
    [FechaHora]     DATETIME      NOT NULL CONSTRAINT [DF_BITACORA_FechaHora] DEFAULT (GETDATE()),
    [IdUsuario]     INT           NULL,
    [NombreUsuario] VARCHAR(100)  NULL,
    [Criticidad]    INT           NOT NULL,
    [Descripcion]   VARCHAR(500)  NOT NULL,
    CONSTRAINT [PK_BITACORA] PRIMARY KEY CLUSTERED ([Id] ASC)
);
GO

CREATE TABLE [dbo].[DV_VERTICAL](
    [Id]             INT IDENTITY(1,1) NOT NULL,
    [NombreTabla]    VARCHAR(100) NOT NULL,
    [DigitoVertical] VARCHAR(255) NOT NULL,
    CONSTRAINT [PK_DV_VERTICAL] PRIMARY KEY CLUSTERED ([Id] ASC),
    CONSTRAINT [UQ_DV_VERTICAL_NombreTabla] UNIQUE NONCLUSTERED ([NombreTabla] ASC)
);
GO

/* ---------------------------------------------------------------------
   3) Stored procedures
   --------------------------------------------------------------------- */

-- ---------- Digitos verificadores ----------
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_ActualizarDVHGenerico]
    @Tabla NVARCHAR(50),
    @Id    INT,
    @DVH   NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;

    IF @Tabla = N'USUARIO'
        UPDATE [dbo].[USUARIO] SET [DigitoVerificador] = @DVH WHERE [Id] = @Id;
    ELSE IF @Tabla = N'PRODUCTO'
        UPDATE [dbo].[PRODUCTO] SET [DVH] = @DVH WHERE [Id] = @Id;
    ELSE IF @Tabla = N'PEDIDO'
        UPDATE [dbo].[PEDIDO] SET [DVH] = @DVH WHERE [Id] = @Id;
    ELSE
        RAISERROR(N'sp_ActualizarDVHGenerico: tabla no valida (%s).', 16, 1, @Tabla);
END
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_ActualizarDVV]
    @NombreTabla VARCHAR(100),
    @DVV         INT
AS
BEGIN
    SET NOCOUNT ON;

    -- Si ya existe el registro de la tabla lo actualiza; si no, lo inserta
    IF EXISTS (SELECT 1 FROM [dbo].[DV_VERTICAL] WHERE [NombreTabla] = @NombreTabla)
        UPDATE [dbo].[DV_VERTICAL]
        SET [DigitoVertical] = CAST(@DVV AS VARCHAR(255))
        WHERE [NombreTabla] = @NombreTabla;
    ELSE
        INSERT INTO [dbo].[DV_VERTICAL] ([NombreTabla], [DigitoVertical])
        VALUES (@NombreTabla, CAST(@DVV AS VARCHAR(255)));
END
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[SP_Obtener_DVV]
    @NombreTabla VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT [DigitoVertical]
    FROM [dbo].[DV_VERTICAL]
    WHERE [NombreTabla] = @NombreTabla;
END
GO

-- ---------- Bitacora ----------
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_InsertarBitacora]
    @IdUsuario     INT,
    @NombreUsuario VARCHAR(100),
    @Criticidad    INT,
    @Descripcion   VARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO [dbo].[BITACORA] ([FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion])
    VALUES (GETDATE(), @IdUsuario, @NombreUsuario, @Criticidad, @Descripcion);
END
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_ListarBitacora]
AS
BEGIN
    SET NOCOUNT ON;

    SELECT [Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]
    FROM [dbo].[BITACORA]
    ORDER BY [FechaHora] DESC, [Id] DESC;
END
GO

-- ---------- Usuarios ----------
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_InsertarUsuario]
    @Nombre   NVARCHAR(50),
    @Password NVARCHAR(128),
    @Permiso  NVARCHAR(50),
    @Email    NVARCHAR(100),
    @Telefono NVARCHAR(50),
    @DVH      VARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO [dbo].[USUARIO] ([Nombre], [Password], [Permiso], [Email], [Telefono], [DigitoVerificador])
    VALUES (@Nombre, @Password, @Permiso, @Email, @Telefono, @DVH);

    -- El programa necesita el Id generado para calcular el DVH definitivo
    SELECT CAST(SCOPE_IDENTITY() AS INT);
END
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_ModificarUsuario]
    @Id       INT,
    @Nombre   NVARCHAR(50),
    @Password NVARCHAR(128),
    @Permiso  NVARCHAR(50),
    @Email    NVARCHAR(100),
    @Telefono NVARCHAR(50),
    @DVH      VARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE [dbo].[USUARIO]
    SET [Nombre]            = @Nombre,
        [Password]          = @Password,
        [Permiso]           = @Permiso,
        [Email]             = @Email,
        [Telefono]          = @Telefono,
        [DigitoVerificador] = @DVH
    WHERE [Id] = @Id;
END
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_EliminarUsuario]
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM [dbo].[USUARIO] WHERE [Id] = @Id;
END
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_ListarUsuarios]
AS
BEGIN
    SET NOCOUNT ON;

    SELECT [Id], [Nombre], [Password], [Permiso], [Email], [Telefono], [DigitoVerificador]
    FROM [dbo].[USUARIO];
END
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_ObtenerUsuarioPorId]
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT [Id], [Nombre], [Password], [Permiso], [Email], [Telefono]
    FROM [dbo].[USUARIO]
    WHERE [Id] = @Id;
END
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_ValidarUsuario]
    @nombre NVARCHAR(50),
    @pass   NVARCHAR(128)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT [Id], [Nombre], [Permiso], [Email], [Telefono]
    FROM [dbo].[USUARIO]
    WHERE [Nombre] = @nombre AND [Password] = @pass;
END
GO

-- ---------- Productos ----------
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_InsertarProducto]
    @Nombre      NVARCHAR(100),
    @Tipo        NVARCHAR(50),
    @Precio      DECIMAL(18,2),
    @StockActual INT,
    @StockMinimo INT,
    @DVH         VARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO [dbo].[PRODUCTO] ([Nombre], [Tipo], [Precio], [StockActual], [StockMinimo], [DVH])
    VALUES (@Nombre, @Tipo, @Precio, @StockActual, @StockMinimo, @DVH);

    -- El programa necesita el Id generado para calcular el DVH definitivo
    SELECT CAST(SCOPE_IDENTITY() AS INT);
END
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_ModificarProducto]
    @Id          INT,
    @Nombre      NVARCHAR(100),
    @Tipo        NVARCHAR(50),
    @Precio      DECIMAL(18,2),
    @StockActual INT,
    @StockMinimo INT,
    @DVH         VARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE [dbo].[PRODUCTO]
    SET [Nombre]      = @Nombre,
        [Tipo]        = @Tipo,
        [Precio]      = @Precio,
        [StockActual] = @StockActual,
        [StockMinimo] = @StockMinimo,
        [DVH]         = @DVH
    WHERE [Id] = @Id;
END
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_ListarProductos]
AS
BEGIN
    SET NOCOUNT ON;

    SELECT [Id], [Nombre], [Tipo], [Precio], [StockActual], [StockMinimo], [DVH]
    FROM [dbo].[PRODUCTO];
END
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_ObtenerProductoPorId]
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT [Id], [Nombre], [Tipo], [Precio], [StockActual], [StockMinimo], [DVH]
    FROM [dbo].[PRODUCTO]
    WHERE [Id] = @Id;
END
GO

-- ---------- Pedidos ----------
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_InsertarPedido]
    @IdUsuario  INT,
    @Fecha      DATETIME,
    @Estado     NVARCHAR(30),
    @MontoTotal DECIMAL(18,2),
    @DVH        VARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO [dbo].[PEDIDO] ([IdUsuario], [Fecha], [Estado], [MontoTotal], [DVH])
    VALUES (@IdUsuario, @Fecha, @Estado, @MontoTotal, @DVH);

    SELECT CAST(SCOPE_IDENTITY() AS INT);
END
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_InsertarDetallePedido]
    @IdPedido   INT,
    @IdProducto INT,
    @Cantidad   INT,
    @Subtotal   DECIMAL(18,2)
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO [dbo].[DETALLE_PEDIDO] ([IdPedido], [IdProducto], [Cantidad], [Subtotal])
    VALUES (@IdPedido, @IdProducto, @Cantidad, @Subtotal);
END
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_ActualizarEstadoPedido]
    @IdPedido INT,
    @Estado   NVARCHAR(30),
    @DVH      VARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE [dbo].[PEDIDO]
    SET [Estado] = @Estado,
        [DVH]    = @DVH       -- el DVH incluye el estado, por eso se actualiza junto con el
    WHERE [Id] = @IdPedido;
END
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_ObtenerTodosLosPedidos]
AS
BEGIN
    SET NOCOUNT ON;

    SELECT p.[Id], p.[Fecha], p.[Estado], p.[MontoTotal], p.[IdUsuario], p.[DVH],
           u.[Nombre] AS NombreCliente, u.[Email], u.[Telefono]
    FROM [dbo].[PEDIDO] p
    INNER JOIN [dbo].[USUARIO] u ON p.[IdUsuario] = u.[Id]
    ORDER BY p.[Fecha] DESC;
END
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_ObtenerPedidoPorId]
    @IdPedido INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT p.[Id], p.[Fecha], p.[Estado], p.[MontoTotal], p.[IdUsuario], p.[DVH],
           u.[Nombre] AS NombreCliente, u.[Email], u.[Telefono]
    FROM [dbo].[PEDIDO] p
    INNER JOIN [dbo].[USUARIO] u ON p.[IdUsuario] = u.[Id]
    WHERE p.[Id] = @IdPedido;
END
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_ObtenerDetallePedidoPorId]
    @IdPedido INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT d.[Cantidad], d.[Subtotal],
           pr.[Id] AS IdProducto, pr.[Nombre] AS NombreProducto, pr.[Tipo] AS TipoProducto, pr.[Precio] AS PrecioUnitario
    FROM [dbo].[DETALLE_PEDIDO] d
    INNER JOIN [dbo].[PRODUCTO] pr ON d.[IdProducto] = pr.[Id]
    WHERE d.[IdPedido] = @IdPedido;
END
GO

-- ---------- Backup ----------
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_RealizarBackupFull]
    @Path NVARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;

    -- Si la carpeta de destino no existe, intenta crearla (BACKUP no la crea por si solo)
    DECLARE @Pos INT = CHARINDEX(N'\', REVERSE(@Path));
    IF @Pos > 0
    BEGIN
        DECLARE @Carpeta NVARCHAR(500) = LEFT(@Path, LEN(@Path) - @Pos);
        BEGIN TRY
            EXEC master.dbo.xp_create_subdir @Carpeta;
        END TRY
        BEGIN CATCH
            SET @Carpeta = @Carpeta; -- si no se pudo crear, BACKUP informara el error real
        END CATCH
    END

    -- (sin COMPRESSION: SQL Server Express no la soporta)
    BACKUP DATABASE [PETSHOP]
    TO DISK = @Path
    WITH INIT, CHECKSUM, NAME = N'Backup Manual Webmaster';
END
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_ListarBackups]
    @Db NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT bmf.physical_device_name AS RutaArchivo,
           bs.backup_finish_date    AS Fecha,
           bs.database_name         AS NombreBaseDatos
    FROM msdb.dbo.backupset bs
    INNER JOIN msdb.dbo.backupmediafamily bmf ON bs.media_set_id = bmf.media_set_id
    WHERE bs.database_name = @Db
      AND bs.type = 'D'          -- solo backups completos
    ORDER BY bs.backup_finish_date DESC;
END
GO

/* ---------------------------------------------------------------------
   4) Datos (export de la base PETSHOP al 11/11/2026 21:07)
   --------------------------------------------------------------------- */
SET IDENTITY_INSERT [dbo].[USUARIO] ON;
INSERT [dbo].[USUARIO] ([Id], [Nombre], [Password], [Permiso], [Email], [Telefono], [DigitoVerificador]) VALUES (2, N'axel', N'4183b9f5ed14b64d012ce1e728cfa1e7afc399cb82b6729b222784db6b1a50a7', N'ADMIN', N'axel@gmail.com', N'1112341232', N'3642437a104b0c7b31542913dc0f5277184be11880b1edb47e67e85d02e77fdd')
INSERT [dbo].[USUARIO] ([Id], [Nombre], [Password], [Permiso], [Email], [Telefono], [DigitoVerificador]) VALUES (3, N'Barbie', N'15065d771f7c8746bd30c125f9bb68a5ec7a84fccd7f0a82b38e760f39521c05', N'WEBMASTER', N'barbie@gmail.com', N'1120206565', N'e32631f9f060d1d13e6484be7491b36f34efd571f05f2d6f0025fabaa8dd78d3')
INSERT [dbo].[USUARIO] ([Id], [Nombre], [Password], [Permiso], [Email], [Telefono], [DigitoVerificador]) VALUES (5, N'PRUEBA1', N'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855', N'USUARIO', N'olo@gmail.com', N'1145787845', N'187af3de11806f319bef38916c4f282fa9f3e49da5f4e484c30be93ddab9a341')
SET IDENTITY_INSERT [dbo].[USUARIO] OFF;
GO

SET IDENTITY_INSERT [dbo].[PRODUCTO] ON;
INSERT [dbo].[PRODUCTO] ([Id], [Nombre], [Tipo], [Precio], [StockActual], [StockMinimo], [DVH]) VALUES (1, N'Antipulgas Pipeta x3', N'Salud', 15000.00, 8, 3, N'af7278a9c268f4056ce21f0a6e8af95692d875b8d40beb0db1ca50d469de63c4')
INSERT [dbo].[PRODUCTO] ([Id], [Nombre], [Tipo], [Precio], [StockActual], [StockMinimo], [DVH]) VALUES (2, N'Juguete Pelota Squeaker', N'Juguete', 6000.00, 10, 5, N'f65ea94ec445606ce7838ca5679602cbd1e5e99c454e627320095e33ed710a46')
INSERT [dbo].[PRODUCTO] ([Id], [Nombre], [Tipo], [Precio], [StockActual], [StockMinimo], [DVH]) VALUES (3, N'Alimento Medicado Gatos 2kg', N'Salud', 30000.00, 5, 4, N'e935b350fdcb103a760fc0f9ba20f528789df88f8207e2a11634c43f9828fc29')
INSERT [dbo].[PRODUCTO] ([Id], [Nombre], [Tipo], [Precio], [StockActual], [StockMinimo], [DVH]) VALUES (4, N'Snack Dental Perros 200g', N'Salud', 4500.00, 15, 5, N'57bf87c684047ef0c2f21557a05eacdf60ce87a67369c03e4e03af26a8385ecc')
INSERT [dbo].[PRODUCTO] ([Id], [Nombre], [Tipo], [Precio], [StockActual], [StockMinimo], [DVH]) VALUES (5, N'Rascador para Gatos con Catnip', N'Juguete', 18500.00, 6, 2, N'5524aead784600a75802eac73671ac5a6551fd3048c350afc346f29223ebb2ab')
INSERT [dbo].[PRODUCTO] ([Id], [Nombre], [Tipo], [Precio], [StockActual], [StockMinimo], [DVH]) VALUES (6, N'Shampoo Antipulgas 250ml', N'Salud', 9800.00, 10, 4, N'd200ee7b2a9934668f5e7320fabcdb42b27876b4e1f84d0c6538d39cf1a70fb4')
INSERT [dbo].[PRODUCTO] ([Id], [Nombre], [Tipo], [Precio], [StockActual], [StockMinimo], [DVH]) VALUES (7, N'Hueso de Goma Mordillo', N'Juguete', 3500.00, 25, 8, N'b5f1b7d4fc04ad3c9e6e27ba7339491d293e0b4205a925c7566c8c052409481d')
INSERT [dbo].[PRODUCTO] ([Id], [Nombre], [Tipo], [Precio], [StockActual], [StockMinimo], [DVH]) VALUES (8, N'Alimento Cachorros 15kg', N'Salud', 42000.00, 10, 3, N'aacc03522977ba5233130c27cec565aa7cd1b70b17d8e2169f31096d12dedd2f')
INSERT [dbo].[PRODUCTO] ([Id], [Nombre], [Tipo], [Precio], [StockActual], [StockMinimo], [DVH]) VALUES (9, N'Prueba 1', N'Higiene', 1000.00, 2000, 100, N'29b0a70b51017cb72998fd6eb8f6690bdbd366bd56b00d504a8811afffae4ed2')
INSERT [dbo].[PRODUCTO] ([Id], [Nombre], [Tipo], [Precio], [StockActual], [StockMinimo], [DVH]) VALUES (10, N'Prueba 2', N'Snacks', 1.00, 20, 10, N'4bf09602e7a4dcd430856f77d00432af696acad5d3dfa5262c8264f89c70b502')
INSERT [dbo].[PRODUCTO] ([Id], [Nombre], [Tipo], [Precio], [StockActual], [StockMinimo], [DVH]) VALUES (11, N'Sal de ba' + NCHAR(241) + N'o Mascotas', N'Higiene', 2000.00, 20, 10, N'612dd4a0016af1589184d0240309fce1c67b269c85d669de638abb181df1223f')
SET IDENTITY_INSERT [dbo].[PRODUCTO] OFF;
GO

SET IDENTITY_INSERT [dbo].[PEDIDO] ON;
INSERT [dbo].[PEDIDO] ([Id], [Fecha], [IdUsuario], [MontoTotal], [Estado], [DVH]) VALUES (2, CAST(N'2026-07-20T23:08:52.827' AS DateTime), 2, 84000.00, N'Pendiente', N'ee7ee4320adcce73163935bce590bd402581d94420ee8df98969be7ce52640ef')
INSERT [dbo].[PEDIDO] ([Id], [Fecha], [IdUsuario], [MontoTotal], [Estado], [DVH]) VALUES (3, CAST(N'2026-07-20T23:10:15.557' AS DateTime), 2, 30.00, N'Entregado', N'60dc3be96726ae6704e72c3286aa27b8a62945310d84be3a5939607df0b88f39')
INSERT [dbo].[PEDIDO] ([Id], [Fecha], [IdUsuario], [MontoTotal], [Estado], [DVH]) VALUES (4, CAST(N'2026-07-20T23:15:10.193' AS DateTime), 2, 60000.00, N'Pendiente', N'93118f001307a0a8c57d8ced1596ae28e39493175f332ad662098df8d95023e2')
INSERT [dbo].[PEDIDO] ([Id], [Fecha], [IdUsuario], [MontoTotal], [Estado], [DVH]) VALUES (5, CAST(N'2026-07-21T22:20:27.127' AS DateTime), 2, 9000.00, N'Aprobado', N'61e620280ea0e2254226ce8f6f6dd3b333cc47c1a29d0414af36789deddb3723')
INSERT [dbo].[PEDIDO] ([Id], [Fecha], [IdUsuario], [MontoTotal], [Estado], [DVH]) VALUES (6, CAST(N'2026-07-22T01:13:01.853' AS DateTime), 2, 120000.00, N'Aprobado', N'1b91087dc163bf2062691298667ca5a2366c630edc3a7d937b1366fd5a440e35')
INSERT [dbo].[PEDIDO] ([Id], [Fecha], [IdUsuario], [MontoTotal], [Estado], [DVH]) VALUES (7, CAST(N'2026-07-22T01:18:35.390' AS DateTime), 2, 108000.00, N'Aprobado', N'3b82a96c93cceb92b38fde632cfe930a9f46d6ea0c259e9ce9f5c9da39b44ca4')
INSERT [dbo].[PEDIDO] ([Id], [Fecha], [IdUsuario], [MontoTotal], [Estado], [DVH]) VALUES (8, CAST(N'2026-07-22T01:22:55.593' AS DateTime), 2, 295000.00, N'Enviado', N'356b4f5e6584351e52c90dcc7e619deddeb5367d1d8365200282259019ab0e90')
INSERT [dbo].[PEDIDO] ([Id], [Fecha], [IdUsuario], [MontoTotal], [Estado], [DVH]) VALUES (9, CAST(N'2026-07-22T01:31:48.250' AS DateTime), 2, 126000.00, N'Enviado', N'a9efc8d2ac62b7d251a855511edb3d76f11bdc618b4f8d7f3ab8b87313f2c12d')
INSERT [dbo].[PEDIDO] ([Id], [Fecha], [IdUsuario], [MontoTotal], [Estado], [DVH]) VALUES (10, CAST(N'2026-07-26T18:45:44.030' AS DateTime), 3, 30000.00, N'Enviado', N'6f4c93bdc5c60c1e5f80016a8c01c3185e6bf3e6847030718cec9c533c305531')
INSERT [dbo].[PEDIDO] ([Id], [Fecha], [IdUsuario], [MontoTotal], [Estado], [DVH]) VALUES (11, CAST(N'2026-07-26T18:46:49.473' AS DateTime), 3, 3000.00, N'Pendiente', N'd90b873427385b630f651f4f2812499a64e1625d47d9514a15a637872ee7d694')
INSERT [dbo].[PEDIDO] ([Id], [Fecha], [IdUsuario], [MontoTotal], [Estado], [DVH]) VALUES (12, CAST(N'2026-07-26T18:46:57.607' AS DateTime), 3, 30000.00, N'Pendiente', N'dfb4dd4bae1c392d5fec438cdfa8972682f078eb2496f7986e07024e241de160')
INSERT [dbo].[PEDIDO] ([Id], [Fecha], [IdUsuario], [MontoTotal], [Estado], [DVH]) VALUES (13, CAST(N'2026-10-15T15:39:11.000' AS DateTime), 3, 21000.00, N'Pendiente', N'3f779ce9291453e18666ed423dd898b5d45942f83915580e12a5d3380f1361e5')
INSERT [dbo].[PEDIDO] ([Id], [Fecha], [IdUsuario], [MontoTotal], [Estado], [DVH]) VALUES (14, CAST(N'2026-10-27T11:07:24.000' AS DateTime), 3, 30000.00, N'Pendiente', N'1e5ba9e81bd3615647958363e494598d0e63cdda4db88bdfe23ef75e782a06fb')
SET IDENTITY_INSERT [dbo].[PEDIDO] OFF;
GO

SET IDENTITY_INSERT [dbo].[DETALLE_PEDIDO] ON;
INSERT [dbo].[DETALLE_PEDIDO] ([Id], [IdPedido], [IdProducto], [Cantidad], [Subtotal]) VALUES (1, 3, 3, 3, 84000.00)
INSERT [dbo].[DETALLE_PEDIDO] ([Id], [IdPedido], [IdProducto], [Cantidad], [Subtotal]) VALUES (2, 4, 1, 4, 60000.00)
INSERT [dbo].[DETALLE_PEDIDO] ([Id], [IdPedido], [IdProducto], [Cantidad], [Subtotal]) VALUES (3, 5, 2, 2, 9000.00)
INSERT [dbo].[DETALLE_PEDIDO] ([Id], [IdPedido], [IdProducto], [Cantidad], [Subtotal]) VALUES (4, 6, 2, 20, 120000.00)
INSERT [dbo].[DETALLE_PEDIDO] ([Id], [IdPedido], [IdProducto], [Cantidad], [Subtotal]) VALUES (5, 7, 2, 18, 108000.00)
INSERT [dbo].[DETALLE_PEDIDO] ([Id], [IdPedido], [IdProducto], [Cantidad], [Subtotal]) VALUES (6, 8, 3, 10, 280000.00)
INSERT [dbo].[DETALLE_PEDIDO] ([Id], [IdPedido], [IdProducto], [Cantidad], [Subtotal]) VALUES (7, 8, 1, 1, 15000.00)
INSERT [dbo].[DETALLE_PEDIDO] ([Id], [IdPedido], [IdProducto], [Cantidad], [Subtotal]) VALUES (8, 9, 8, 3, 126000.00)
INSERT [dbo].[DETALLE_PEDIDO] ([Id], [IdPedido], [IdProducto], [Cantidad], [Subtotal]) VALUES (9, 10, 3, 1, 30000.00)
INSERT [dbo].[DETALLE_PEDIDO] ([Id], [IdPedido], [IdProducto], [Cantidad], [Subtotal]) VALUES (10, 11, 2, 1, 6000.00)
INSERT [dbo].[DETALLE_PEDIDO] ([Id], [IdPedido], [IdProducto], [Cantidad], [Subtotal]) VALUES (11, 12, 3, 1, 30000.00)
INSERT [dbo].[DETALLE_PEDIDO] ([Id], [IdPedido], [IdProducto], [Cantidad], [Subtotal]) VALUES (12, 13, 1, 1, 15000.00)
INSERT [dbo].[DETALLE_PEDIDO] ([Id], [IdPedido], [IdProducto], [Cantidad], [Subtotal]) VALUES (13, 13, 2, 1, 6000.00)
INSERT [dbo].[DETALLE_PEDIDO] ([Id], [IdPedido], [IdProducto], [Cantidad], [Subtotal]) VALUES (14, 14, 3, 1, 30000.00)
SET IDENTITY_INSERT [dbo].[DETALLE_PEDIDO] OFF;
GO

-- Digito verificador vertical (el programa lo guarda como la suma de los DVH numericos; con DVH hexadecimales vale 0)
INSERT [dbo].[DV_VERTICAL] ([Id], [NombreTabla], [DigitoVertical]) VALUES (1, N'USUARIO', N'0')
INSERT [dbo].[DV_VERTICAL] ([Id], [NombreTabla], [DigitoVertical]) VALUES (2, N'PRODUCTO', N'0')
INSERT [dbo].[DV_VERTICAL] ([Id], [NombreTabla], [DigitoVertical]) VALUES (3, N'PEDIDO', N'0')
GO

SET IDENTITY_INSERT [dbo].[BITACORA] ON;
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (1, CAST(N'2026-10-08T22:11:26.487' AS DateTime), 0, N'Sistema / An' + NCHAR(243) + N'nimo', 1, N'Base de datos PETSHOP creada con ScriptPETSHOP.sql.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (2, CAST(N'2026-10-08T22:12:10.430' AS DateTime), 3, N'Barbie', 1, N'El usuario Barbie inici' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (3, CAST(N'2026-10-08T22:12:36.460' AS DateTime), 3, N'Barbie', 5, N'El Webmaster Barbie RESTAUR' + NCHAR(211) + N' la base de datos desde el archivo: C:\BackupsPetShop\PetShop_Backup_20261008_221231.bak')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (4, CAST(N'2026-10-15T15:30:32.057' AS DateTime), 3, N'Barbie', 1, N'El usuario Barbie inici' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (5, CAST(N'2026-10-15T15:38:54.197' AS DateTime), 3, N'Barbie', 1, N'El usuario Barbie inici' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (6, CAST(N'2026-10-15T15:39:11.143' AS DateTime), 3, N'Barbie', 2, N'El usuario Barbie realiz' + NCHAR(243) + N' una compra exitosa por un monto total de $21000,00')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (7, CAST(N'2026-10-15T15:39:43.580' AS DateTime), 3, N'Barbie', 1, N'El usuario: Barbie cerr' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (8, CAST(N'2026-10-15T21:46:28.230' AS DateTime), 3, N'Barbie', 1, N'El usuario Barbie inici' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (9, CAST(N'2026-10-15T21:47:18.747' AS DateTime), 3, N'Barbie', 1, N'El usuario Barbie inici' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (10, CAST(N'2026-10-15T21:47:41.187' AS DateTime), 3, N'Barbie', 1, N'El usuario Barbie inici' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (11, CAST(N'2026-10-15T22:19:00.203' AS DateTime), 3, N'Barbie', 1, N'El usuario Barbie inici' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (12, CAST(N'2026-10-15T22:24:41.177' AS DateTime), 3, N'Barbie', 1, N'El usuario Barbie inici' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (13, CAST(N'2026-10-27T11:05:48.193' AS DateTime), 0, N'Sistema / An' + NCHAR(243) + N'nimo', 3, N'Intento fallido de inicio de sesi' + NCHAR(243) + N'n con el usuario: barbie')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (14, CAST(N'2026-10-27T11:05:55.770' AS DateTime), 0, N'Sistema / An' + NCHAR(243) + N'nimo', 3, N'Intento fallido de inicio de sesi' + NCHAR(243) + N'n con el usuario: barbie')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (15, CAST(N'2026-10-27T11:06:08.617' AS DateTime), 3, N'Barbie', 1, N'El usuario Barbie inici' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (16, CAST(N'2026-10-27T11:07:20.517' AS DateTime), 3, N'Barbie', 1, N'El usuario Barbie inici' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (17, CAST(N'2026-10-27T11:07:24.630' AS DateTime), 3, N'Barbie', 2, N'El usuario Barbie realiz' + NCHAR(243) + N' una compra exitosa por un monto total de $30000,00')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (18, CAST(N'2026-10-27T11:07:27.343' AS DateTime), 3, N'Barbie', 1, N'El usuario: Barbie cerr' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (19, CAST(N'2026-11-11T20:27:58.920' AS DateTime), 3, N'Barbie', 1, N'El usuario Barbie inici' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (20, CAST(N'2026-11-11T20:30:52.587' AS DateTime), 3, N'Barbie', 1, N'El usuario Barbie inici' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (21, CAST(N'2026-11-11T20:31:33.973' AS DateTime), 3, N'Barbie', 1, N'El usuario Barbie inici' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (22, CAST(N'2026-11-11T20:35:06.680' AS DateTime), 3, N'Barbie', 1, N'El usuario Barbie inici' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (23, CAST(N'2026-11-11T20:39:33.873' AS DateTime), 3, N'Barbie', 1, N'El usuario Barbie inici' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (24, CAST(N'2026-11-11T20:42:41.920' AS DateTime), 3, N'Barbie', 1, N'El usuario Barbie inici' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (25, CAST(N'2026-11-11T20:44:14.053' AS DateTime), 3, N'Barbie', 1, N'El usuario Barbie inici' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (26, CAST(N'2026-11-11T20:55:38.487' AS DateTime), 3, N'Barbie', 1, N'El usuario Barbie inici' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (27, CAST(N'2026-11-11T20:55:54.113' AS DateTime), 3, N'Barbie', 1, N'El usuario: Barbie cerr' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (28, CAST(N'2026-11-11T20:56:03.207' AS DateTime), 0, N'Sistema / An' + NCHAR(243) + N'nimo', 3, N'Intento fallido de inicio de sesi' + NCHAR(243) + N'n con el usuario: admin')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (29, CAST(N'2026-11-11T20:56:08.837' AS DateTime), 0, N'Sistema / An' + NCHAR(243) + N'nimo', 3, N'Intento fallido de inicio de sesi' + NCHAR(243) + N'n con el usuario: admin')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (30, CAST(N'2026-11-11T20:56:17.433' AS DateTime), 0, N'Sistema / An' + NCHAR(243) + N'nimo', 3, N'Intento fallido de inicio de sesi' + NCHAR(243) + N'n con el usuario: admin')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (31, CAST(N'2026-11-11T20:56:21.473' AS DateTime), 0, N'Sistema / An' + NCHAR(243) + N'nimo', 3, N'Intento fallido de inicio de sesi' + NCHAR(243) + N'n con el usuario: admin')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (32, CAST(N'2026-11-11T20:56:27.603' AS DateTime), 0, N'Sistema / An' + NCHAR(243) + N'nimo', 3, N'Intento fallido de inicio de sesi' + NCHAR(243) + N'n con el usuario: admin')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (33, CAST(N'2026-11-11T21:01:47.347' AS DateTime), 0, N'Sistema / An' + NCHAR(243) + N'nimo', 3, N'Intento fallido de inicio de sesi' + NCHAR(243) + N'n con el usuario: axel')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (34, CAST(N'2026-11-11T21:01:56.420' AS DateTime), 0, N'Sistema / An' + NCHAR(243) + N'nimo', 3, N'Intento fallido de inicio de sesi' + NCHAR(243) + N'n con el usuario: lauti')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (35, CAST(N'2026-11-11T21:02:11.240' AS DateTime), 3, N'Barbie', 1, N'El usuario Barbie inici' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (36, CAST(N'2026-11-11T21:04:40.110' AS DateTime), 2, N'axel', 1, N'El usuario axel inici' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (37, CAST(N'2026-11-11T21:04:48.717' AS DateTime), 2, N'axel', 4, N'El administrador axel elimin' + NCHAR(243) + N' al usuario con ID 4.')
INSERT [dbo].[BITACORA] ([Id], [FechaHora], [IdUsuario], [NombreUsuario], [Criticidad], [Descripcion]) VALUES (38, CAST(N'2026-11-11T21:05:40.537' AS DateTime), 2, N'axel', 1, N'El usuario: axel cerr' + NCHAR(243) + N' sesi' + NCHAR(243) + N'n correctamente.')
SET IDENTITY_INSERT [dbo].[BITACORA] OFF;
GO

/* ---------------------------------------------------------------------
   5) Procedimiento de restauracion (vive en master)
      El programa lo invoca conectado a master para poder dejar la base
      PETSHOP en modo exclusivo mientras se restaura.
   --------------------------------------------------------------------- */
USE [master];
GO

IF OBJECT_ID(N'[dbo].[sp_RestaurarBaseDatos]', N'P') IS NOT NULL
    DROP PROCEDURE [dbo].[sp_RestaurarBaseDatos];
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE PROCEDURE [dbo].[sp_RestaurarBaseDatos]
    @Path NVARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;

    -- Desconecta a cualquier usuario de PETSHOP y lo deja exclusivo para este proceso
    IF DB_ID(N'PETSHOP') IS NOT NULL
        ALTER DATABASE [PETSHOP] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;

    BEGIN TRY
        RESTORE DATABASE [PETSHOP]
        FROM DISK = @Path
        WITH REPLACE, RECOVERY;
    END TRY
    BEGIN CATCH
        -- Si la restauracion fallo, la base no debe quedar bloqueada en modo exclusivo
        BEGIN TRY
            IF DB_ID(N'PETSHOP') IS NOT NULL
                ALTER DATABASE [PETSHOP] SET MULTI_USER;
        END TRY
        BEGIN CATCH
            SET @Path = @Path;
        END CATCH;

        THROW;
    END CATCH

    ALTER DATABASE [PETSHOP] SET MULTI_USER;
END
GO

/* ---------------------------------------------------------------------
   6) Carpeta de backups por defecto (la que usa la pantalla de Backup)
      Si SQL Server no tiene permisos para crearla, se crea sola la primera
      vez que se genera un backup, o puede crearse a mano.
   --------------------------------------------------------------------- */
BEGIN TRY
    EXEC master.dbo.xp_create_subdir N'C:\BackupsPetShop';
END TRY
BEGIN CATCH
    PRINT N'Aviso: no se pudo crear C:\BackupsPetShop. Crear la carpeta a mano y darle permisos de escritura al servicio de SQL Server.';
END CATCH
GO

/* ---------------------------------------------------------------------
   7) Verificacion rapida: deberia mostrar 3 usuarios, 11 productos,
      13 pedidos, 14 detalles, 3 digitos verticales y 38 registros de bitacora.
   --------------------------------------------------------------------- */
USE [PETSHOP];
GO
SELECT (SELECT COUNT(*) FROM [dbo].[USUARIO])         AS Usuarios,
       (SELECT COUNT(*) FROM [dbo].[PRODUCTO])        AS Productos,
       (SELECT COUNT(*) FROM [dbo].[PEDIDO])          AS Pedidos,
       (SELECT COUNT(*) FROM [dbo].[DETALLE_PEDIDO])  AS Detalles,
       (SELECT COUNT(*) FROM [dbo].[DV_VERTICAL])     AS DigitosVerticales,
       (SELECT COUNT(*) FROM [dbo].[BITACORA])        AS Bitacora;
GO
