using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace DAL
{
    public class ACCESO
    {
        // Cadena de conexion por defecto (SQL Server Express local, autenticacion de Windows).
        // Se puede cambiar sin recompilar agregando <connectionStrings> con name="PETSHOP" en el Web.config del GUI.
        private const string connectionStringPorDefecto = @"Integrated Security=SSPI;Initial Catalog=PETSHOP;Data Source=localhost\SQLEXPRESS";

        private string connectionString
        {
            get
            {
                ConnectionStringSettings cfg = ConfigurationManager.ConnectionStrings["PETSHOP"];
                if (cfg != null && !string.IsNullOrWhiteSpace(cfg.ConnectionString))
                    return cfg.ConnectionString;

                return connectionStringPorDefecto;
            }
        }

        public int Escribir(string nombreStoredProcedure, List<SqlParameter> parametros = null)
        {
            using (SqlConnection con = new SqlConnection(connectionString))
            {
                using (SqlCommand cmd = new SqlCommand(nombreStoredProcedure, con))
                {
                    cmd.CommandType = CommandType.StoredProcedure;
                    if (parametros != null) cmd.Parameters.AddRange(parametros.ToArray());

                    con.Open();
                    return cmd.ExecuteNonQuery();
                }
            }
        }
        public object EjecutarEscalar(string nombreStoredProcedure, List<SqlParameter> parametros = null)
        {
            using (SqlConnection con = new SqlConnection(connectionString))
            {
                using (SqlCommand cmd = new SqlCommand(nombreStoredProcedure, con))
                {
                    cmd.CommandType = CommandType.StoredProcedure;
                    if (parametros != null) cmd.Parameters.AddRange(parametros.ToArray());

                    con.Open();
                    return cmd.ExecuteScalar(); // Devuelve el primer valor de la consulta
                }
            }
        }
        public DataTable Leer(string nombreStoredProcedure, List<SqlParameter> parametros = null)
        {
            // Si SQL Server falla (base inexistente, servicio detenido, SP faltante) el error se propaga:
            // antes se tragaba y la pantalla quedaba vacia sin explicacion.
            DataTable dt = new DataTable();
            using (SqlConnection con = new SqlConnection(connectionString))
            {
                using (SqlCommand cmd = new SqlCommand(nombreStoredProcedure, con))
                {
                    cmd.CommandType = CommandType.StoredProcedure;
                    if (parametros != null) cmd.Parameters.AddRange(parametros.ToArray());

                    using (SqlDataAdapter da = new SqlDataAdapter(cmd))
                    {
                        con.Open();
                        da.Fill(dt);
                    }
                }
            }
            return dt;
        }
        public SqlParameter CrearParametro(string nombre, string valor)
        {
            SqlParameter param = new SqlParameter(nombre, valor);
            param.DbType = DbType.String;
            return param;
        }
        public SqlParameter CrearParametro(string nombre, int valor)
        {
            SqlParameter param = new SqlParameter(nombre, valor);
            param.DbType = DbType.Int32;
            return param;
        }
        public SqlParameter CrearParametro(string nombre, float valor)
        {
            SqlParameter param = new SqlParameter(nombre, valor);
            param.DbType = DbType.Single;
            return param;
        }
        public SqlParameter CrearParametro(string nombre, DateTime fecha)
        {
            SqlParameter param = new SqlParameter(nombre, fecha);
            param.DbType = DbType.DateTime;
            return param;
        }

        public int EscribirEnMaster(string nombreStoredProcedure, List<SqlParameter> parametros = null)
        {
            // Misma instancia que la cadena normal pero apuntando a 'master': asi se libera la base PETSHOP
            // y se puede restaurar sin que nuestra propia conexion la mantenga ocupada.
            SqlConnectionStringBuilder sb = new SqlConnectionStringBuilder(connectionString);
            sb.InitialCatalog = "master";
            sb.Pooling = false;

            using (SqlConnection con = new SqlConnection(sb.ConnectionString))
            {
                using (SqlCommand cmd = new SqlCommand(nombreStoredProcedure, con))
                {
                    cmd.CommandType = CommandType.StoredProcedure;
                    cmd.CommandTimeout = 300; // un RESTORE puede tardar mas que los 30 s por defecto
                    if (parametros != null) cmd.Parameters.AddRange(parametros.ToArray());

                    con.Open();
                    return cmd.ExecuteNonQuery();
                }
            }
        }
    }
}
