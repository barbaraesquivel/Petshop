using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.Services;

namespace WebApplication1
{
    /// <summary>
    /// Descripción breve de WebService1
    /// </summary>
    [WebService(Namespace = "http://tempuri.org/")]
    [WebServiceBinding(ConformsTo = WsiProfiles.BasicProfile1_1)]
    [System.ComponentModel.ToolboxItem(false)]
    // Para permitir que se llame a este servicio web desde un script, usando ASP.NET AJAX, quite la marca de comentario de la línea siguiente. 
    // [System.Web.Script.Services.ScriptService]
    public class WebService1 : System.Web.Services.WebService
    {

        [WebMethod]
        public string HelloWorld()
        {
            return "Hola a todos";
        }

        // Subtotal de un ítem del carrito: precio por cantidad
        [WebMethod(Description = "Subtotal de un ítem: precio x cantidad")]
        public decimal calcularsubtotal(decimal n1, int n2)
        {
            decimal subtotal = 0;
            return subtotal = n1 * n2;
        }

        // Recibe el precio y la cantidad de cada ítem del carrito (misma posición en ambos arrays)
        [WebMethod(Description = "Total del carrito: suma de precio x cantidad de cada ítem")]
        public decimal CalcularTotal(decimal[] precios, int[] cantidades)
        {
            if (precios == null || cantidades == null || precios.Length != cantidades.Length)
                throw new ArgumentException("Debe haber una cantidad por cada precio.");

            decimal total = 0;
            for (int i = 0; i < precios.Length; i++)
            {
                total = total + precios[i] * cantidades[i];
            }
            return total;
        }
    }
}
