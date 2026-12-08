using System;
using System.Collections.Generic;
using System.Data.SqlClient;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace DAL
{
    public abstract class MAPPER<T>
    {
        public DAL.ACCESO acceso = new DAL.ACCESO();
        public abstract void Insertar(T obj);

        public abstract void Modificar(T obj);

        public abstract void Eliminar(T obj);

        public abstract List<T> Listar();

        // El DVH incluye el Id de la fila, que en un INSERT recien se conoce despues de insertar.
        // Por eso, luego de insertar se vuelve a calcular el DVH con el Id real y se guarda con este metodo.
        protected void GuardarDVH(string nombreTabla, int id, string dvh)
        {
            List<SqlParameter> parametros = new List<SqlParameter>();
            parametros.Add(new SqlParameter("@Tabla", nombreTabla));
            parametros.Add(new SqlParameter("@Id", id));
            parametros.Add(new SqlParameter("@DVH", dvh));

            acceso.Escribir("sp_ActualizarDVHGenerico", parametros);
        }
    }
}
