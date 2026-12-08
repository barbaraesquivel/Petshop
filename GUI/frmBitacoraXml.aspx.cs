using BE;
using SERVICIO;
using System;
using System.Web;
using System.Web.UI;
using System.Xml;
using System.Xml.Xsl;

namespace GUI
{
    public partial class frmBitacoraXml : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            var usuarioActual = SESSION_MANAGER.ObtenerInstancia().ObtenerUsuario();
            if (usuarioActual == null || usuarioActual.Permiso != PERMISO.WEBMASTER)
            {
                Response.Redirect("frmMenuPrincipal.aspx");
                return;
            }

            if (Request.QueryString["descargar"] == "1")
            {
                EntregarXmlCrudo();
                return;
            }

            MostrarConFormato();
        }

        // Aplica el XSL al XML y muestra el resultado
        private void MostrarConFormato()
        {
            XmlDocument xml = BitacoraXmlService.Cargar();

            XslCompiledTransform transformacion = new XslCompiledTransform();
            transformacion.Load(Server.MapPath("~/Estilos/Bitacora.xsl"));

            Response.Clear();
            Response.ContentType = "text/html";
            Response.Charset = "utf-8";
            transformacion.Transform(xml, null, Response.Output);
            Response.Flush();
            Response.End();
        }

        private void EntregarXmlCrudo()
        {
            XmlDocument xml = BitacoraXmlService.Cargar();

            Response.Clear();
            Response.ContentType = "text/xml";
            Response.AddHeader("Content-Disposition", "attachment; filename=Bitacora.xml");
            xml.Save(Response.OutputStream);
            Response.Flush();
            Response.End();
        }
    }
}
