using BE;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Net.Http;
using System.Text;
using System.Threading.Tasks;
using System.Web;

namespace SERVICIO
{
    public class SESSION_MANAGER
    {
        private static SESSION_MANAGER instancia;

        public SESSION_MANAGER() 
        {
        
        }

        public static SESSION_MANAGER ObtenerInstancia()
        {
            if (instancia == null)
            {
                instancia = new SESSION_MANAGER();
            }
            return instancia;
        }

        public static bool Login(USUARIO usuario)
        {
            BE.USUARIO usuarioValidado = ValidarUsuario(usuario);

            SERVICIO.BITACORA_BLL gestorBitacora = new BITACORA_BLL();

            if (usuarioValidado != null)
            {
                HttpContext.Current.Session["Usuario"] = usuarioValidado;

                gestorBitacora.RegistrarBitacora("El usuario " + usuarioValidado.Nombre + " inició sesión correctamente.", 1);

                return true;
            }
            else
            {
                gestorBitacora.RegistrarBitacora("Intento fallido de inicio de sesión con el usuario: " + usuario.Nombre, 3);
            }

            return false;
        }

        public void Logout()
        {
            BE.USUARIO actual = ObtenerUsuario();

            if (actual != null)
            {
                SERVICIO.BITACORA_BLL gestorBitacora = new BITACORA_BLL();
                gestorBitacora.RegistrarBitacora("El usuario: " + actual.Nombre + " cerró sesión correctamente.", 1);
            }

            if (HttpContext.Current != null && HttpContext.Current.Session != null)
            {
                HttpContext.Current.Session.Clear();
                HttpContext.Current.Session.Abandon();
            }
        }

        public USUARIO ObtenerUsuario()
        {
            // SESSION_MANAGER es un singleton compartido por TODOS los visitantes de la aplicación, así que
            // el usuario logueado se lee siempre de la Session del visitante actual. Antes se cacheaba en un
            // campo: el primero que entraba quedaba "pegado" y los demás actuaban con su perfil.
            if (HttpContext.Current != null && HttpContext.Current.Session != null)
            {
                return HttpContext.Current.Session["Usuario"] as BE.USUARIO;
            }
            return null;
        }

        public static BE.USUARIO ValidarUsuario(USUARIO usu)
        {
            // Nos aseguramos de que el hasheo ocurra de forma centralizada acá
            string passwordHasheada = SEGURIDAD.ENCRIPTADO.Hashear(usu.Password);

            USUARIO usuarioParaValidar = new USUARIO();
            usuarioParaValidar.Nombre = usu.Nombre;
            usuarioParaValidar.Password = passwordHasheada;

            DAL.MP_USUARIO mapperUsuario = new DAL.MP_USUARIO();
            return mapperUsuario.ValidarUsuario(usuarioParaValidar);
        }

    }
}
