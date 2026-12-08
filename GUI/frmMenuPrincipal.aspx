<%@ Page Language="C#" AutoEventWireup="true" CodeBehind="frmMenuPrincipal.aspx.cs" Inherits="GUI.MenúPrincipal" %>

<!DOCTYPE html>
<html lang="es">
<head runat="server">
    <meta charset="utf-8" />
    <title>Petshop - Menú Principal</title>
    <link href="Estilos/MenuPrincipal_Estilos.css" rel="stylesheet" type="text/css" />
</head>
<body>
    <form id="form1" runat="server">
        
        <!-- Barra superior -->
        <header>
            <div class="header-content">
                <h1>🐾 Petshop</h1>
                
                                <!-- MENÚ DE NAVEGACIÓN CON DESGLOSE (COMPOSITE) -->
                <asp:Panel ID="pnlMenuAdmin" runat="server" CssClass="admin-menu-panel">
                    <nav class="nav-menu">
                        <ul class="menu-list">
                            <li class="menu-item"><a href="frmMenuPrincipal.aspx">Inicio</a></li>
            
                            <!-- 1. Carpeta de Gestión del Negocio -->
                            <asp:Panel ID="pnlCarpetaGestion" runat="server" CssClass="menu-item dropdown" TagName="li">
                                <a href="javascript:void(0);" class="drop-btn">Gestión ▾</a>
                                <div class="dropdown-content">
                                    <asp:LinkButton ID="lnkGestionPedidos" runat="server" OnClick="btnIrGestionPedidos_Click">Gestionar Pedidos</asp:LinkButton>
                                    <asp:LinkButton ID="lnkGestionProductos" runat="server" OnClick="btnIrGestionProductos_Click">Gestionar Productos</asp:LinkButton>
                                    <asp:LinkButton ID="lnkGestionUsuarios" runat="server" OnClick="btnIrGestionUsuarios_Click">Gestionar Usuarios</asp:LinkButton>
                                </div>
                            </asp:Panel>

                            <!-- 2. Carpeta de Seguridad y Sistema -->
                            <asp:Panel ID="pnlCarpetaSistema" runat="server" CssClass="menu-item dropdown" TagName="li">
                                <a href="javascript:void(0);" class="drop-btn">Sistema y Seguridad ▾</a>
                                <div class="dropdown-content">
                                    <asp:LinkButton ID="lnkBitacora" runat="server" OnClick="btnIrBitacora_Click">Bitácora</asp:LinkButton>
                                    <asp:LinkButton ID="lnkDigitosVerificadores" runat="server" OnClick="btnIrDigitosVerificadores_Click">Dígitos Verificadores</asp:LinkButton>
                                    <asp:LinkButton ID="lnkBackup" runat="server" OnClick="btnIrBackup_Click">Backup y Restauración</asp:LinkButton>
                                </div>
                            </asp:Panel>
                        </ul>
                    </nav>
                </asp:Panel>
            </div>

            <div class="user-info">
                <span>Hola, <asp:Label ID="lblUsuarioLogueado" runat="server" Text="Usuario"></asp:Label></span>
                <asp:Button ID="btnCerrarSesion" runat="server" Text="Salir" CssClass="btn btn-danger" OnClick="btnCerrarSesion_Click" />
            </div>
        </header>

        <!-- Contenido -->
        <div class="container">
            
            <div class="top-bar">
                <h2>Catálogo de Productos</h2>
                <asp:Button ID="btnVerCarrito" runat="server" Text="🛒 Ver Carrito (0)" CssClass="btn btn-success" OnClick="btnVerCarrito_Click" />
            </div>

            <asp:Label ID="lblMensaje" runat="server" CssClass="mensaje"></asp:Label>

            <!-- Listado con Repeater -->
            <div class="grid-productos">
                <asp:Repeater ID="rptProductos" runat="server" OnItemCommand="rptProductos_ItemCommand">
                    <ItemTemplate>
                        <div class="card-producto">
                            <div>
                                <!-- Tipo de producto -->
                                <span class='<%# Eval("Tipo").ToString() == "Salud" ? "badge badge-salud" : "badge badge-juguete" %>'>
                                    <%# Eval("Tipo") %>
                                </span>
                                
                                <h3><%# Eval("Nombre") %></h3>
                                <div class="precio">$ <%# Eval("Precio") %></div>
                                <div class="stock">Stock disponible: <%# Eval("StockActual") %></div>
                            </div>

                            <div>
                                <div class="input-group">
                                    <label>Cant:</label>
                                    <asp:TextBox ID="txtCantidad" runat="server" Text="1" TextMode="Number" min="1"></asp:TextBox>
                                </div>
                                <asp:Button ID="btnAgregar" runat="server" Text="Agregar al Carrito" 
                                    CommandName="Agregar" 
                                    CommandArgument='<%# Eval("Id") %>' 
                                    CssClass="btn btn-primary" />
                            </div>
                        </div>
                    </ItemTemplate>
                </asp:Repeater>
            </div>

        </div>

    </form>
</body>
</html>
