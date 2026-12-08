<?xml version="1.0" encoding="utf-8"?>
<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:output method="html" encoding="utf-8" indent="no" doctype-system="about:legacy-compat" />

  <xsl:template match="/Bitacora">
    <html lang="es">
      <head>
        <meta charset="utf-8" />
        <title>PetShop - Bitácora XML</title>
        <style>
          * { box-sizing: border-box; }
          body { margin: 0; font-family: "Segoe UI", Arial, sans-serif; background: #f4f6fb; color: #2c3e50; }
          .ancho { max-width: 1100px; margin: 0 auto; padding: 0 20px; }

          .banner { background: linear-gradient(135deg, #2c3e50, #3d6a99); color: #fff; padding: 24px 0; }
          .banner h1 { margin: 0 0 6px 0; font-size: 26px; }
          .banner p { margin: 0; opacity: .85; font-size: 14px; }

          .contenido { padding-top: 26px; padding-bottom: 50px; }

          .flujo { display: flex; align-items: center; justify-content: center; gap: 14px; flex-wrap: wrap;
                   background: #fff; border-radius: 10px; padding: 16px 20px; margin-bottom: 22px;
                   box-shadow: 0 2px 8px rgba(0,0,0,.07); font-size: 14px; }
          .caja { padding: 9px 16px; border-radius: 8px; font-weight: 700; border: 2px solid; }
          .caja-xml { background: #fff4e5; border-color: #e67e22; color: #a85a0b; }
          .caja-xsl { background: #f3e9fb; border-color: #8e44ad; color: #6c3483; }
          .caja-html { background: #e8f8f0; border-color: #27ae60; color: #1e8449; }
          .flecha { font-size: 22px; color: #95a5a6; }

          .tarjetas { display: flex; flex-wrap: wrap; gap: 14px; margin-bottom: 22px; }
          .tarjeta { flex: 1 1 140px; background: #fff; border-radius: 10px; padding: 16px 18px;
                     border-top: 4px solid #95a5a6; box-shadow: 0 2px 8px rgba(0,0,0,.07); }
          .tarjeta .numero { font-size: 32px; font-weight: 700; line-height: 1; }
          .tarjeta .rotulo { margin-top: 6px; font-size: 12px; text-transform: uppercase; letter-spacing: .5px; color: #7f8c8d; }
          .t-total { border-top-color: #34495e; }
          .t-login { border-top-color: #3498db; }
          .t-error { border-top-color: #c0392b; }
          .t-alta  { border-top-color: #27ae60; }
          .t-baja  { border-top-color: #e67e22; }
          .t-mod   { border-top-color: #8e44ad; }

          .panel { background: #fff; border-radius: 10px; box-shadow: 0 2px 8px rgba(0,0,0,.07); overflow: hidden; margin-bottom: 22px; }
          .panel h2 { margin: 0; padding: 14px 20px; font-size: 16px; background: #eef2f7; border-bottom: 1px solid #dde3ec; }
          .panel h2 small { font-weight: 400; color: #7f8c8d; margin-left: 8px; }
          .panel-xml h2 { background: #fff4e5; border-bottom-color: #f5d9b0; }

          pre.codigo { margin: 0; padding: 18px 22px; background: #1e2a38; color: #d6e4f0;
                       font-family: Consolas, "Courier New", monospace; font-size: 14px; line-height: 1.6;
                       max-height: 340px; overflow: auto; }
          .pi  { color: #7f8c8d; }
          .tag { color: #6cb6ff; }
          .at  { color: #f0a94a; }
          .val { color: #7fdc8c; }
          .txt { color: #ffffff; }

          table { width: 100%; border-collapse: collapse; }
          th { text-align: left; font-size: 12px; text-transform: uppercase; letter-spacing: .5px;
               color: #7f8c8d; padding: 10px 16px; background: #fafbfd; border-bottom: 1px solid #e6eaf0; }
          td { padding: 11px 16px; font-size: 14px; border-bottom: 1px solid #f0f2f6; }
          tr:nth-child(even) td { background: #fafbfd; }
          tr:hover td { background: #eef5ff; }
          .col-id { color: #95a5a6; width: 50px; }
          .col-fecha { white-space: nowrap; color: #566573; }

          .badge { display: inline-block; padding: 3px 11px; border-radius: 12px; font-size: 12px; font-weight: 700; color: #fff; background: #95a5a6; }
          .b-login { background: #3498db; }
          .b-error { background: #c0392b; }
          .b-alta  { background: #27ae60; }
          .b-baja  { background: #e67e22; }
          .b-mod   { background: #8e44ad; }

          .vacio { padding: 40px; text-align: center; color: #95a5a6; }
        </style>
      </head>
      <body>

        <div class="banner">
          <div class="ancho">
            <h1>&#128062; PetShop &#8212; Bit&#225;cora de eventos (XML)</h1>
            <p>Cada acci&#243;n importante del sistema se guarda como un nodo XML y se muestra con una hoja de estilos XSLT</p>
          </div>
        </div>

        <div class="ancho contenido">

          <div class="flujo">
            <span class="caja caja-xml">&#128196; Bitacora.xml (datos)</span>
            <span class="flecha">&#10133;</span>
            <span class="caja caja-xsl">&#127912; Bitacora.xsl (XSLT: dise&#241;o)</span>
            <span class="flecha">&#10145;</span>
            <span class="caja caja-html">&#128421; Esta p&#225;gina</span>
          </div>

          <div class="tarjetas">
            <div class="tarjeta t-total">
              <div class="numero"><xsl:value-of select="count(Evento)" /></div>
              <div class="rotulo">Eventos totales</div>
            </div>
            <div class="tarjeta t-login">
              <div class="numero"><xsl:value-of select="count(Evento[normalize-space(concat(Tipo, Detalle)) = 'login'])" /></div>
              <div class="rotulo">Ingresos</div>
            </div>
            <div class="tarjeta t-error">
              <div class="numero"><xsl:value-of select="count(Evento[normalize-space(concat(Tipo, Detalle)) = 'login erroneo'])" /></div>
              <div class="rotulo">Accesos fallidos</div>
            </div>
            <div class="tarjeta t-alta">
              <div class="numero"><xsl:value-of select="count(Evento[normalize-space(concat(Tipo, Detalle)) = 'alta'])" /></div>
              <div class="rotulo">Altas</div>
            </div>
            <div class="tarjeta t-baja">
              <div class="numero"><xsl:value-of select="count(Evento[normalize-space(concat(Tipo, Detalle)) = 'baja'])" /></div>
              <div class="rotulo">Bajas</div>
            </div>
            <div class="tarjeta t-mod">
              <div class="numero"><xsl:value-of select="count(Evento[normalize-space(concat(Tipo, Detalle)) = 'modificacion'])" /></div>
              <div class="rotulo">Modificaciones</div>
            </div>
          </div>

          <div class="panel panel-xml">
            <h2>&#128196; As&#237; est&#225; guardado en Bitacora.xml <small>(el XML real, sin formato)</small></h2>
            <pre class="codigo"><span class="pi">&lt;?xml version="1.0" encoding="utf-8"?&gt;</span><xsl:text>&#10;</xsl:text><span class="pi">&lt;?xml-stylesheet type="text/xsl" href="../Estilos/Bitacora.xsl"?&gt;</span><xsl:text>&#10;</xsl:text><span class="tag">&lt;Bitacora</span><xsl:text> </xsl:text><span class="at">sistema</span>=<span class="val">"<xsl:value-of select="@sistema" />"</span><span class="tag">&gt;</span><xsl:text>&#10;</xsl:text><xsl:apply-templates select="Evento" mode="codigo" /><span class="tag">&lt;/Bitacora&gt;</span></pre>
          </div>

          <div class="panel">
            <h2>&#128203; El mismo XML, ya con formato <small>(del m&#225;s reciente al m&#225;s antiguo)</small></h2>
            <xsl:choose>
              <xsl:when test="Evento">
                <table>
                  <thead>
                    <tr>
                      <th>#</th>
                      <th>Fecha y hora</th>
                      <th>Usuario</th>
                      <th>Tipo</th>
                      <th>Acci&#243;n</th>
                    </tr>
                  </thead>
                  <tbody>
                    <!-- del más nuevo al más viejo -->
                    <xsl:apply-templates select="Evento">
                      <xsl:sort select="@Fecha" order="descending" />
                      <xsl:sort select="@Id" data-type="number" order="descending" />
                    </xsl:apply-templates>
                  </tbody>
                </table>
              </xsl:when>
              <xsl:otherwise>
                <div class="vacio">Todav&#237;a no hay eventos registrados.</div>
              </xsl:otherwise>
            </xsl:choose>
          </div>

        </div>
      </body>
    </html>
  </xsl:template>

  <!-- Cada Evento escrito como código XML -->
  <xsl:template match="Evento" mode="codigo">
    <xsl:text>  </xsl:text><span class="tag">&lt;Evento</span>
    <xsl:for-each select="@*">
      <xsl:text> </xsl:text><span class="at"><xsl:value-of select="name()" /></span>=<span class="val">"<xsl:value-of select="." />"</span>
    </xsl:for-each>
    <span class="tag">&gt;</span><xsl:text>&#10;</xsl:text>
    <xsl:for-each select="*">
      <xsl:text>    </xsl:text><span class="tag">&lt;<xsl:value-of select="name()" />&gt;</span><span class="txt"><xsl:value-of select="." /></span><span class="tag">&lt;/<xsl:value-of select="name()" />&gt;</span><xsl:text>&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>  </xsl:text><span class="tag">&lt;/Evento&gt;</span><xsl:text>&#10;</xsl:text>
  </xsl:template>

  <!-- Cada Evento es una fila de la tabla -->
  <xsl:template match="Evento">
    <!-- Los eventos viejos guardaban el tipo en Detalle -->
    <xsl:variable name="tipo" select="normalize-space(concat(Tipo, Detalle))" />

    <tr>
      <td class="col-id"><xsl:value-of select="@Id" /></td>
      <td class="col-fecha"><xsl:value-of select="@Fecha" /></td>
      <td><b><xsl:value-of select="Usuario" /></b></td>
      <td>
        <xsl:if test="$tipo != ''">
          <span>
            <!-- Color de la etiqueta según el tipo -->
            <xsl:attribute name="class">
              <xsl:choose>
                <xsl:when test="$tipo = 'login'">badge b-login</xsl:when>
                <xsl:when test="$tipo = 'login erroneo'">badge b-error</xsl:when>
                <xsl:when test="$tipo = 'alta'">badge b-alta</xsl:when>
                <xsl:when test="$tipo = 'baja'">badge b-baja</xsl:when>
                <xsl:when test="$tipo = 'modificacion'">badge b-mod</xsl:when>
                <xsl:otherwise>badge</xsl:otherwise>
              </xsl:choose>
            </xsl:attribute>
            <xsl:value-of select="$tipo" />
          </span>
        </xsl:if>
      </td>
      <td><xsl:value-of select="Accion" /></td>
    </tr>
  </xsl:template>

</xsl:stylesheet>
