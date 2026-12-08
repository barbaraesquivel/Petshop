
![C#](https://img.shields.io/badge/C%23-239120?style=flat-square&logo=csharp&logoColor=white)
![ASP.NET](https://img.shields.io/badge/ASP.NET_Web_Forms-512BD4?style=flat-square&logo=dotnet&logoColor=white)
![SQL Server](https://img.shields.io/badge/SQL_Server-CC2927?style=flat-square&logo=microsoftsqlserver&logoColor=white)
![XML](https://img.shields.io/badge/XML_+_XSLT-F7931E?style=flat-square&logo=xml&logoColor=white)

Tienda online de productos para mascotas, hecha con ASP.NET Web Forms y SQL Server para el final de Desarrollo Web. Tiene catálogo, carrito y pedidos para los clientes, y un panel de gestión para administradores y para el WebMaster.

![Catálogo de productos](capturas/catalogo.png)

## Qué hace

**Clientes**
- Ven el catálogo con la categoría, el precio y el stock disponible de cada producto
- Agregan productos al carrito eligiendo la cantidad y confirman la compra

**Administración**
- Gestión de productos: alta y modificación, con precio, tipo, stock y stock mínimo
- Aviso cuando un producto llega al stock mínimo o queda por debajo
- Gestión de pedidos y cambio de estado
- Gestión de usuarios y sus permisos

![Gestión de productos](capturas/gestion-productos.png)

## Seguridad

### Usuarios y permisos
- Las contraseñas se guardan hasheadas con SHA-256; el hash se calcula en un solo lugar (`SESSION_MANAGER`) antes de validar contra la base.
- Hay tres permisos: **Usuario**, **Administrador** y **WebMaster**. Cada página revisa quién está logueado y, si no tiene permiso, lo redirige al menú o al login.
- El WebMaster tiene acceso de solo lectura en productos, pedidos y usuarios, y es el único que entra a bitácora, dígitos verificadores y backups.
- La sesión de cada visitante es independiente: el usuario logueado se lee siempre de su propia `Session`.
- Al cerrar sesión, la sesión se limpia y se abandona.
- Las consultas a la base usan parámetros, para evitar inyección SQL.

### Dígitos verificadores
- Usuarios, productos y pedidos tienen un dígito verificador horizontal (DVH) por fila y uno vertical (DVV) por tabla.
- En cada login se verifica la integridad de toda la base. Si se detecta que alguien modificó datos por fuera del sistema, **el sistema se bloquea**: solo el WebMaster puede entrar, y lo hace directo al panel de dígitos verificadores.
- Desde ese panel se ve exactamente qué tabla y qué registro fallaron, y se puede recalcular los dígitos o restaurar el último backup.

### Bitácora
Hay dos bitácoras:
- **En la base de datos**, con nivel de criticidad: logins, intentos fallidos, accesos bloqueados, compras, cambios en productos, pedidos y usuarios, alertas de integridad, backups y restores.
- **En XML**: cada evento se guarda como un nodo en `Bitacora.xml` y se muestra con una hoja de estilos XSLT, con contadores por tipo (ingresos, accesos fallidos, altas, bajas y modificaciones). El archivo está en `App_Data`, así que no se puede abrir directamente por URL, y el WebMaster lo puede descargar.

![Bitácora en XML](capturas/bitacora-xml.png)

### Backup y restore
- El WebMaster puede generar un backup completo de la base y restaurarla desde cualquier backup de la lista.
- Cada backup y restore queda registrado en la bitácora.

## Web service

El proyecto incluye un web service SOAP (`WebService1.asmx`) que calcula el subtotal de cada ítem y el total del carrito.

## Estructura

```
GUI/              → páginas web (Web Forms), estilos y XSLT
BE/               → entidades
BLL/              → lógica de negocio (carrito, pedidos, productos, usuarios)
DAL/              → acceso a datos y script de la base
SERVICIO/         → sesión, bitácora, dígitos verificadores y backup
SEGURIDAD/        → hash de contraseñas
WebApplication1/  → web service
```

## Para correrlo

Necesitás Visual Studio 2022 y SQL Server Express.

1. Ejecutá `DAL/ScriptBD/ScriptPETSHOP.sql` para crear la base `PETSHOP`.
2. Si tu instancia no es `localhost\SQLEXPRESS`, cambiá la cadena de conexión en `GUI/Web.config`.
3. Abrí `PETSHOP.sln`, dejá `GUI` como proyecto de inicio y ejecutá con F5.

---

Hecho por [Barbara Esquivel](https://github.com/barbaraesquivel)
