using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace BE
{
    public class PRODUCTO : IVerificarDigitos
    {
		private int id;
		public int Id
		{
			get { return id; }
			set { id = value; }
		}

		private string  nombre;
		public string  Nombre
		{
			get { return nombre; }
			set { nombre = value; }
		}


		private string tipo;
		public string Tipo
		{
			get { return tipo; }
			set { tipo = value; }
		}

		private Decimal precio;
		public Decimal Precio
		{
			get { return precio; }
			set { precio = value; }
		}

		private int stockActual;
		public int StockActual
		{
			get { return stockActual; }
			set { stockActual = value; }
		}

		private int stockMinimo;
		public int StockMinimo
		{
			get { return stockMinimo; }
			set { stockMinimo = value; }
		}

        private string dvh;
        public string Dvh
        {
            get { return dvh; }
            set { dvh = value; }
        }

        public string CalcularDVH()
        {
            // El precio se formatea siempre igual (dos decimales, punto) sin importar la configuracion regional
            // del equipo; antes "15000,00" vs "15000" daba un DVH distinto segun como llegara el valor.
            string precioStr = Precio.ToString("0.00", System.Globalization.CultureInfo.InvariantCulture);
            string cadena = $"{Id}{Nombre}{Tipo}{precioStr}{StockActual}{StockMinimo}";

            return SEGURIDAD.ENCRIPTADO.Hashear(cadena);
        }
    }
}
