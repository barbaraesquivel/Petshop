using System;
using System.Collections.Generic;
using System.Configuration;
using System.Linq;
using System.Net;
using System.Web.Services.Protocols;

namespace BLL
{
    public class CARRITO
    {
        // URLs del web service por defecto (las de IIS Express para WebApplication1)
        private const string UrlsPorDefecto =
            "https://localhost:44390/WebService1.asmx;http://localhost:61252/WebService1.asmx";

        private const int TimeoutMilisegundos = 5000;

        private readonly List<string> urls;
        private string urlQueFunciona;
        private bool servicioCaido;
        private string ultimoError = "";

        public CARRITO()
        {
            // Las URLs se leen del Web.config (ServicioCarritoUrls), separadas por ;
            string configuradas = ConfigurationManager.AppSettings["ServicioCarritoUrls"];
            if (string.IsNullOrWhiteSpace(configuradas))
                configuradas = UrlsPorDefecto;

            urls = configuradas
                .Split(new[] { ';' }, StringSplitOptions.RemoveEmptyEntries)
                .Select(u => u.Trim())
                .Where(u => u.Length > 0)
                .ToList();
        }

        // True si el último cálculo lo hizo el web service
        public bool UsoServicioWeb { get; private set; }

        public string Estado
        {
            get
            {
                if (UsoServicioWeb)
                    return "Cálculo realizado por el Web Service: " + urlQueFunciona;

                return "Web Service no disponible (" + ultimoError + "). Se calculó localmente.";
            }
        }

        // Subtotal de cada ítem (web method calcularsubtotal)
        public void CalcularSubtotales(BE.CARRITO carrito)
        {
            foreach (BE.ITEM_CARRITO item in carrito.Items)
            {
                decimal precio = item.Producto.Precio;
                int cantidad = item.Cantidad;

                item.Subtotal = Invocar(
                    servicio => servicio.calcularsubtotal(precio, cantidad),
                    () => precio * cantidad);
            }
        }

        // Total del carrito (web method CalcularTotal)
        public decimal CalcularTotal(BE.CARRITO carrito)
        {
            decimal[] precios = carrito.Items.Select(i => i.Producto.Precio).ToArray();
            int[] cantidades = carrito.Items.Select(i => i.Cantidad).ToArray();

            carrito.CostoTotal = Invocar(
                servicio => servicio.CalcularTotal(precios, cantidades),
                () => carrito.Items.Sum(i => i.Producto.Precio * i.Cantidad));

            return carrito.CostoTotal;
        }

        // Llama al web service probando cada URL; si ninguna responde, calcula localmente
        private decimal Invocar(Func<localhost.WebService1, decimal> llamada, Func<decimal> calculoLocal)
        {
            if (!servicioCaido)
            {
                IEnumerable<string> candidatas = urlQueFunciona == null
                    ? urls
                    : new[] { urlQueFunciona }.Concat(urls.Where(u => u != urlQueFunciona));

                foreach (string url in candidatas)
                {
                    localhost.WebService1 proxy = null;
                    try
                    {
                        proxy = new localhost.WebService1();
                        proxy.Url = url;
                        proxy.Timeout = TimeoutMilisegundos;

                        decimal resultado = llamada(proxy);

                        urlQueFunciona = url;
                        UsoServicioWeb = true;
                        return resultado;
                    }
                    catch (Exception ex) when (ex is WebException || ex is SoapException || ex is InvalidOperationException)
                    {
                        ultimoError = Resumir(ex);
                    }
                    finally
                    {
                        if (proxy != null)
                            proxy.Dispose();
                    }
                }

                servicioCaido = true;
            }

            UsoServicioWeb = false;
            return calculoLocal();
        }

        private static string Resumir(Exception ex)
        {
            string mensaje = ex.Message ?? "";
            return mensaje.Length > 120 ? mensaje.Substring(0, 120) + "..." : mensaje;
        }
    }
}
