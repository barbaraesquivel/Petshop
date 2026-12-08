PetShop

Tienda online de productos para mascotas, hecha con ASP.NET Web Forms y SQL Server. Es la versión final del proyecto (antes hubo una primera versión y una v2).

Del lado del cliente se puede registrar, ver el catálogo, armar el carrito, hacer pedidos y seguirlos desde "Mis pedidos". Del lado del administrador hay un panel para manejar productos y stock, usuarios y roles, y los pedidos (ver el detalle, avanzar el estado o cancelarlos).

Seguridad

Le puse bastante foco a la seguridad y a la integridad de los datos.

Usuarios y acceso

Las contraseñas nunca se guardan en texto plano: se guarda su hash SHA-256 y el login compara hashes.
Hay tres roles: Usuario, Admin y WebMaster. Cada página verifica que haya una sesión iniciada y que el rol alcance para entrar; si no, te manda al login.
Todas las consultas a la base usan parámetros, para evitar inyección SQL.

Dígitos verificadores

Cada fila de Productos y Pedidos tiene un dígito verificador horizontal (DVH), y cada tabla tiene sus dígitos verificadores verticales (DVV) en una tabla aparte.
Con eso el sistema detecta si alguien modificó una fila directamente en la base, o si agregó, borró o reordenó filas.
La integridad se revisa al iniciar la aplicación y al empezar cada sesión. Si algo está alterado, el sistema se bloquea: solo el WebMaster puede entrar, y el resto de los usuarios no puede loguearse hasta que se resuelva.
Desde el panel del WebMaster se ve qué falló y se puede recalcular los dígitos o restaurar un backup para desbloquear el sistema.

Bitácora

Se registran los logins (exitosos, fallidos y bloqueados), los logouts, los accesos, los cambios de pedidos y de perfil, las alertas de integridad, los backups y restores, y los errores.
El WebMaster puede consultarla con filtros.

Backup y restore

Al arrancar se genera un backup inicial si no hay ninguno, y después se pueden hacer manualmente desde el panel.
Se guardan los últimos 7; los más viejos se borran solos.
Se puede restaurar cualquiera desde la lista.

Errores

Si se cae la conexión con la base, la aplicación lo detecta y no se rompe.
Los errores no controlados se registran en la bitácora y el usuario ve una página de error genérica, sin detalles técnicos.
Estructura

El proyecto está separado en capas: PetSHOP (las páginas web), BLL (lógica de negocio), DAL (acceso a datos), BE (entidades), SERV (sesión y bitácora) y SEGURIDAD (encriptación). Los scripts de la base están en sql/.

Para correrlo

Necesitás Visual Studio 2022, .NET Framework 4.7.2 y SQL Server.

Creá una base llamada PetShop y corré los scripts de sql/.
Poné tu cadena de conexión en DAL/ConexionBD.cs.
Abrí PetSHOP.sln y ejecutá con F5.
