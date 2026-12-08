using SERVICIO;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;

namespace GUI
{
    public partial class frmCarrito : System.Web.UI.Page
    {
        BLL.PEDIDO gestorPedido = new BLL.PEDIDO();
        BLL.PRODUCTO gestorProducto = new BLL.PRODUCTO();
        BLL.CARRITO gestorCarrito = new BLL.CARRITO();
        SERVICIO.BITACORA_BLL gestorBitacora = new BITACORA_BLL();

        protected void Page_Load(object sender, EventArgs e)
        {
            if (SESSION_MANAGER.ObtenerInstancia().ObtenerUsuario() == null)
            {
                Response.Redirect("frmLogin.aspx");
            }

            if (!IsPostBack)
            {
                CargarCarrito();
            }
        }

        private void CargarCarrito()
        {
            BE.CARRITO carrito = Session["Carrito"] as BE.CARRITO;

            if (carrito == null || carrito.Items.Count == 0)
            {
                pnlConProductos.Visible = false;
                pnlCarritoVacio.Visible = true;
                btnConfirmarCompra.Visible = false; // Ocultamos confirmar si no hay nada
                lblTotalGeneral.Text = "0.00";
            }
            else
            {
                pnlConProductos.Visible = true;
                pnlCarritoVacio.Visible = false;
                btnConfirmarCompra.Visible = true;

                // Subtotales y total los calcula el web service (antes del DataBind para que se muestren)
                gestorCarrito.CalcularSubtotales(carrito);
                decimal total = gestorCarrito.CalcularTotal(carrito);

                //Repeater
                rptCarrito.DataSource = carrito.Items;
                rptCarrito.DataBind();

                lblTotalGeneral.Text = total.ToString("N2");
                MostrarEstadoServicio();
            }
        }

        // El aviso se muestra solo si calculó el Web Service
        private void MostrarEstadoServicio()
        {
            lblEstadoServicio.Visible = gestorCarrito.UsoServicioWeb;

            if (gestorCarrito.UsoServicioWeb)
            {
                lblEstadoServicio.Text = "✔ " + gestorCarrito.Estado;
                lblEstadoServicio.CssClass = "estado-servicio estado-ok";
            }
        }

        protected void btnConfirmarCompra_Click(object sender, EventArgs e)
        {
            //Confirmar Compra

            BE.CARRITO carrito = Session["Carrito"] as BE.CARRITO;
            BE.USUARIO usuarioActual = SESSION_MANAGER.ObtenerInstancia().ObtenerUsuario();

            if (carrito != null && carrito.Items.Count > 0 && usuarioActual != null)
            {
                try
                {
                    //Armamos el objeto PEDIDO
                    BE.PEDIDO nuevoPedido = new BE.PEDIDO();
                    nuevoPedido.Cliente = usuarioActual;
                    nuevoPedido.Fecha = DateTime.Now;
                    nuevoPedido.Estado = "Pendiente"; //Queda pendiente para que el admin lo gestione

                    // 1) Se vuelve a leer cada producto de la BD: el carrito guarda una copia de cuando se agregó
                    //    (precio y stock pueden haber cambiado) y no se debe vender más de lo que hay.
                    List<BE.PRODUCTO> productosActuales = new List<BE.PRODUCTO>();

                    foreach (var itemCarrito in carrito.Items)
                    {
                        BE.PRODUCTO actual = gestorProducto.ObtenerPorId(itemCarrito.Producto.Id);

                        if (actual == null)
                            throw new Exception("El producto \"" + itemCarrito.Producto.Nombre + "\" ya no está disponible.");

                        if (actual.StockActual < itemCarrito.Cantidad)
                            throw new Exception("Stock insuficiente para \"" + actual.Nombre + "\". Disponible: " + actual.StockActual + ", solicitado: " + itemCarrito.Cantidad + ".");

                        itemCarrito.Producto = actual; // precio y stock vigentes
                        productosActuales.Add(actual);
                    }

                    // Con los precios vigentes, el web service calcula subtotales y total
                    gestorCarrito.CalcularSubtotales(carrito);
                    decimal totalPedido = gestorCarrito.CalcularTotal(carrito);

                    foreach (var itemCarrito in carrito.Items)
                    {
                        BE.ITEM_CARRITO itemPedido = new BE.ITEM_CARRITO();
                        itemPedido.Producto = itemCarrito.Producto;
                        itemPedido.Cantidad = itemCarrito.Cantidad;
                        itemPedido.Subtotal = itemCarrito.Subtotal;
                        nuevoPedido.Items.Add(itemPedido);
                    }

                    nuevoPedido.MontoTotal = totalPedido;

                    // 2) Persistimos el pedido en la base de datos
                    gestorPedido.Insertar(nuevoPedido);

                    // 3) Recién con el pedido guardado se descuenta el stock (y se recalcula el DVH de cada producto)
                    for (int i = 0; i < productosActuales.Count; i++)
                    {
                        BE.PRODUCTO prod = productosActuales[i];
                        prod.StockActual = prod.StockActual - carrito.Items[i].Cantidad;
                        gestorProducto.ActualizarProducto(prod);
                    }

                    gestorBitacora.RegistrarBitacora("El usuario " + usuarioActual.Nombre + " realizó una compra exitosa por un monto total de $" + totalPedido, 2);

                    //Limpiamos el carrito de la sesión tras la compra exitosa
                    Session["Carrito"] = null;

                    //Mostramos éxito y redirigimos (o bloqueamos botones)
                    pnlConProductos.Visible = false;
                    btnConfirmarCompra.Visible = false;
                    btnSeguirComprando.Text = "⬅️ Volver al Menú Principal";

                    lblMensaje.Text = "¡Compra confirmada con éxito! Tu pedido quedó en estado Pendiente de aprobación.";
                    lblMensaje.CssClass = "mensaje text-success";
                }
                catch (Exception ex)
                {
                    gestorBitacora.RegistrarBitacora("Error al procesar la compra del usuario " + usuarioActual.Nombre + ": " + ex.Message, 4);

                    lblMensaje.Text = "Error al procesar la compra: " + ex.Message;
                    lblMensaje.CssClass = "mensaje text-danger";
                }
            }
        }

        protected void btnSeguirComprando_Click(object sender, EventArgs e)
        {
            Response.Redirect("frmMenuPrincipal.aspx");
        }

        protected void rptCarrito_ItemCommand(object source, RepeaterCommandEventArgs e)
        {
            if (e.CommandName == "Quitar")
            {
                int idProductoQuitar = Convert.ToInt32(e.CommandArgument);
                BE.CARRITO carrito = Session["Carrito"] as BE.CARRITO;

                if (carrito != null)
                {
                    // Removemos el ítem de la lista del carrito
                    carrito.Items.RemoveAll(i => i.Producto.Id == idProductoQuitar);
                    Session["Carrito"] = carrito;

                    // Refrescamos la vista
                    CargarCarrito();
                    lblMensaje.Text = "Producto eliminado del carrito.";
                    lblMensaje.CssClass = "mensaje text-danger";
                }
            }
        }
    }
}