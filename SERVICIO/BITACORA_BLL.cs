using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Xml;

namespace SERVICIO
{
    public class BITACORA_BLL
    {
        DAL.MP_BITACORA mapperBitacora = new DAL.MP_BITACORA();

        public void RegistrarBitacora(string descripcion, int criticidad)
        {
            BE.BITACORA log = new BE.BITACORA();
            log.Criticidad = criticidad;
            log.Descripcion = descripcion;

            var usuarioActual = SESSION_MANAGER.ObtenerInstancia().ObtenerUsuario();
            if (usuarioActual != null)
            {
                log.IdUsuario = usuarioActual.Id;
                log.NombreUsuario = usuarioActual.Nombre;
            }
            else
            {
                log.IdUsuario = 0;
                log.NombreUsuario = "Sistema / Anónimo";
            }

            InsertarBitacora(log);
        }

        public List<BE.BITACORA> Listar()
        {
            return mapperBitacora.Listar();
        }

        public void InsertarBitacora(BE.BITACORA bitacora)
        {
            mapperBitacora.Insertar(bitacora);
        }
    }

    public static class BitacoraXmlService
    {
        private const string HojaDeEstilos = "type=\"text/xsl\" href=\"../Estilos/Bitacora.xsl\"";

        // El XML se guarda en App_Data, que no se puede abrir por URL
        private static readonly string CarpetaDatos = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "App_Data");
        private static readonly string RutaArchivo = Path.Combine(CarpetaDatos, "Bitacora.xml");
        private static readonly string RutaArchivoViejo = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "Bitacora.xml");
        private static readonly object _lock = new object();

        public static string ObtenerRuta()
        {
            lock (_lock)
            {
                InicializarArchivo();
                return RutaArchivo;
            }
        }

        public static XmlDocument Cargar()
        {
            lock (_lock)
            {
                InicializarArchivo();

                XmlDocument doc = new XmlDocument();
                doc.Load(RutaArchivo);
                return doc;
            }
        }

        // tipo: login, login erroneo, alta, baja, modificacion
        public static void Registrar(string usuario, string accion, string tipo = "")
        {
            lock (_lock)
            {
                InicializarArchivo();

                XmlDocument doc = new XmlDocument();
                doc.Load(RutaArchivo);
                AsegurarHojaDeEstilos(doc);

                XmlElement raiz = doc.DocumentElement;

                XmlElement evento = doc.CreateElement("Evento");
                evento.SetAttribute("Id", (raiz.SelectNodes("Evento").Count + 1).ToString());
                evento.SetAttribute("Fecha", DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss"));

                evento.AppendChild(CrearElemento(doc, "Usuario", string.IsNullOrEmpty(usuario) ? "Anónimo" : usuario));
                evento.AppendChild(CrearElemento(doc, "Accion", accion));
                evento.AppendChild(CrearElemento(doc, "Tipo", tipo));

                raiz.AppendChild(evento);
                Guardar(doc);
            }
        }

        private static XmlElement CrearElemento(XmlDocument doc, string nombre, string texto)
        {
            XmlElement elemento = doc.CreateElement(nombre);
            elemento.InnerText = texto ?? "";
            return elemento;
        }

        private static void InicializarArchivo()
        {
            if (!Directory.Exists(CarpetaDatos))
                Directory.CreateDirectory(CarpetaDatos);

            if (File.Exists(RutaArchivo))
                return;

            // Si había un Bitacora.xml en la raíz del sitio, se mueve para no perder el historial
            if (File.Exists(RutaArchivoViejo))
            {
                File.Move(RutaArchivoViejo, RutaArchivo);
                return;
            }

            XmlDocument doc = new XmlDocument();
            doc.AppendChild(doc.CreateXmlDeclaration("1.0", "utf-8", null));

            XmlElement raiz = doc.CreateElement("Bitacora");
            raiz.SetAttribute("sistema", "PetShop");
            doc.AppendChild(raiz);

            AsegurarHojaDeEstilos(doc);
            Guardar(doc);
        }

        // Agrega la hoja de estilos para que el navegador muestre el XML con formato
        private static void AsegurarHojaDeEstilos(XmlDocument doc)
        {
            foreach (XmlNode nodo in doc.ChildNodes)
            {
                if (nodo.NodeType == XmlNodeType.ProcessingInstruction && nodo.Name == "xml-stylesheet")
                    return;
            }

            XmlProcessingInstruction pi = doc.CreateProcessingInstruction("xml-stylesheet", HojaDeEstilos);
            doc.InsertBefore(pi, doc.DocumentElement);
        }

        private static void Guardar(XmlDocument doc)
        {
            XmlWriterSettings configuracion = new XmlWriterSettings
            {
                Indent = true,
                IndentChars = "  ",
                Encoding = new UTF8Encoding(false)
            };

            using (XmlWriter escritor = XmlWriter.Create(RutaArchivo, configuracion))
            {
                doc.Save(escritor);
            }
        }
    }
}
