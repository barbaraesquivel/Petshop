using BE;
using SERVICIO;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;

namespace GUI
{
    public partial class frmGestionPedidos : System.Web.UI.Page
    {
        BLL.PEDIDO gestorPedido = new BLL.PEDIDO();
        BITACORA_BLL gestorBitacora = new BITACORA_BLL();
        protected void Page_Load(object sender, EventArgs e)
        {
            var usuario = SESSION_MANAGER.ObtenerInstancia().ObtenerUsuario();
            if (usuario == null || (usuario.Permiso != PERMISO.ADMIN && usuario.Permiso != PERMISO.WEBMASTER))
            {
                Response.Redirect("frmMenuPrincipal.aspx");
            }
            if (!IsPostBack)
            {
                CargarPedidos();
            }
        }

        protected void gvPedidos_RowCommand(object sender, GridViewCommandEventArgs e)
        {
            //validación
            var usuarioActualInstancia = SESSION_MANAGER.ObtenerInstancia().ObtenerUsuario();
            if (usuarioActualInstancia != null && usuarioActualInstancia.Permiso == PERMISO.WEBMASTER && e.CommandName == "ActualizarEstado")
            {
                lblMensaje.Text = "Acción denegada: El perfil WebMaster es de solo lectura.";
                lblMensaje.ForeColor = System.Drawing.Color.Red;
                return;
            }


            int idPedido = Convert.ToInt32(e.CommandArgument);            

            if (e.CommandName == "ActualizarEstado")
            {
                // 1. Buscamos la fila (GridViewRow) donde se hizo clic usando el botón
                Button btn = (Button)e.CommandSource;
                GridViewRow row = (GridViewRow)btn.NamingContainer;

                // 2. Encontramos el DropDownList dentro de esa misma fila
                DropDownList ddlEstado = (DropDownList)row.FindControl("ddlEstado");

                if (ddlEstado != null)
                {
                    string nuevoEstado = ddlEstado.SelectedValue;

                    // 3. Actualizamos en la base de datos
                    gestorPedido.ActualizarEstado(idPedido, nuevoEstado);

                    var usuarioActual = SESSION_MANAGER.ObtenerInstancia().ObtenerUsuario();
                    gestorBitacora.RegistrarBitacora("El administrador " + usuarioActual.Nombre + " actualizó el estado del pedido #" + idPedido + " a: " + nuevoEstado, 2);

                    lblMensaje.Text = "El estado del pedido #" + idPedido + " se actualizó a: " + nuevoEstado;
                    lblMensaje.ForeColor = System.Drawing.Color.Green;

                    CargarPedidos();
                    pnlDetalle.Visible = false;
                }
            }
            else if (e.CommandName == "VerDetalle")
            {
                BE.PEDIDO pedido = gestorPedido.ObtenerPorId(idPedido);
                if (pedido != null)
                {
                    lblIdPedidoDetalle.Text = pedido.Id.ToString();
                    lblClienteDetalle.Text = pedido.Cliente.Nombre + " - Email: " + pedido.Cliente.Email + " - Tel: " + pedido.Cliente.Telefono;
                    lblFechaDetalle.Text = pedido.Fecha.ToString("dd/MM/yyyy HH:mm");

                    gvDetalleItems.DataSource = pedido.Items;
                    gvDetalleItems.DataBind();

                    pnlDetalle.Visible = true;
                }
            }
        }

        private void CargarPedidos()
        {
            List<BE.PEDIDO> lista = gestorPedido.Listar();
            gvPedidos.DataSource = lista;
            gvPedidos.DataBind();

            var usuarioActual = SESSION_MANAGER.ObtenerInstancia().ObtenerUsuario();
            if (usuarioActual != null && usuarioActual.Permiso == PERMISO.WEBMASTER)
            {
                foreach (GridViewRow row in gvPedidos.Rows)
                {
                    // Buscamos el botón de actualizar y el desplegable de estados en cada fila de la grilla
                    Button btnActualizar = (Button)row.FindControl("btnActualizarEstado"); // Asegurate que tu botón en el .aspx tenga este ID
                    DropDownList ddlEstado = (DropDownList)row.FindControl("ddlEstado");

                    if (btnActualizar != null) btnActualizar.Visible = false; // Ocultamos el botón de guardar cambios
                    if (ddlEstado != null) ddlEstado.Enabled = false;       // Deshabilitamos el combo para que no pueda cambiar opciones
                }

                lblMensaje.Text = "Modo Visualización (WebMaster): No cuenta con permisos para modificar pedidos.";
                lblMensaje.ForeColor = System.Drawing.Color.Blue;
            }
        }

        protected void btnVolver_Click(object sender, EventArgs e)
        {
            Response.Redirect("frmMenuPrincipal.aspx");
        }

        protected string ObtenerClaseBadge(string estado)
        {
            switch (estado)
            {
                case "Pendiente": return "badge-pendiente";
                case "Aprobado": return "badge-aprobado";
                case "Enviado": return "badge-enviado";
                case "Entregado": return "badge-entregado";
                case "Cancelado": return "badge-cancelado";
                default: return "badge-pendiente";
            }
        }
    }
}