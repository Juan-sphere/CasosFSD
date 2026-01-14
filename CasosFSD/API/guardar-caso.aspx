<%@ Page Language="C#" %>
<%@ Import Namespace="System.Data.SqlClient" %>
<%@ Import Namespace="Newtonsoft.Json" %>
<%@ Import Namespace="System.Text.RegularExpressions" %>
<%@ Import Namespace="System.IO" %>
<%@ Import Namespace="System.Text" %>
<%@ Import Namespace="System.Collections.Generic" %>
<script runat="server">
protected void Page_Load(object sender, EventArgs e)
{
    Response.ContentType = "application/json";
    Response.AppendHeader("Access-Control-Allow-Origin", "*");
    
    if (Request.HttpMethod == "OPTIONS")
    {
        Response. StatusCode = 200;
        Response.End();
        return;
    }
    
    try
    {
        string json;
        using (StreamReader reader = new StreamReader(Request.InputStream, Encoding.UTF8))
        {
            json = reader.ReadToEnd();
        }
        
        if (string.IsNullOrEmpty(json))
        {
            throw new Exception("No se recibieron datos");
        }
        
        var data = JsonConvert. DeserializeObject<Dictionary<string, object>>(json);
        
        string nombreEntidad = "";
        if (data.ContainsKey("nombreEntidad") && data["nombreEntidad"] != null)
        {
            nombreEntidad = data["nombreEntidad"].ToString();
        }
        
        string estado = "Nuevo";
        if (data.ContainsKey("estado") && data["estado"] != null)
        {
            estado = data["estado"].ToString();
        }
        
        int anio = DateTime.Now.Year;
        if (data.ContainsKey("anio") && data["anio"] != null)
        {
            anio = Convert.ToInt32(data["anio"]);
        }
        
        string descripcion = "";
        if (data.ContainsKey("descripcion") && data["descripcion"] != null)
        {
            descripcion = data["descripcion"].ToString();
        }
        
        string documentoURL = null;
        if (data.ContainsKey("documentoURL") && data["documentoURL"] != null)
        {
            documentoURL = data["documentoURL"].ToString();
        }
        
        string usuario = "sistema";
        if (data.ContainsKey("usuarioCreacion") && data["usuarioCreacion"] != null)
        {
            usuario = data["usuarioCreacion"].ToString();
        }
        
        DateTime?  fechaInicio = null;
        if (data.ContainsKey("fechaInicio") && data["fechaInicio"] != null)
        {
            string fechaInicioStr = data["fechaInicio"].ToString();
            if (! string.IsNullOrEmpty(fechaInicioStr))
            {
                fechaInicio = Convert.ToDateTime(fechaInicioStr);
            }
        }
        
        DateTime? fechaFin = null;
        if (data.ContainsKey("fechaFin") && data["fechaFin"] != null)
        {
            string fechaFinStr = data["fechaFin"].ToString();
            if (!string.IsNullOrEmpty(fechaFinStr))
            {
                fechaFin = Convert.ToDateTime(fechaFinStr);
            }
        }
        
        if (string.IsNullOrEmpty(nombreEntidad))
        {
            throw new Exception("El nombre de la entidad es requerido");
        }
        
        string slug = GenerarSlug(nombreEntidad);
        
        string connStr = "Server=localhost\\SQLEXPRESS;Database=FSD_DB;Integrated Security=True;TrustServerCertificate=True;";
        
        using (SqlConnection conn = new SqlConnection(connStr))
        {
            conn.Open();
            
            string query = @"
                INSERT INTO FSD_Casos (
                    NombreEntidad, Estado, FechaInicio, FechaFin, 
                    Descripcion, DocumentoURL, Activo, 
                    FechaCreacion, UsuarioCreacion, Anio, Slug
                ) VALUES (
                    @Nombre, @Estado, @FechaInicio, @FechaFin,
                    @Descripcion, @DocumentoURL, 1,
                    GETDATE(), @Usuario, @Anio, @Slug
                );
                SELECT SCOPE_IDENTITY();";
            
            using (SqlCommand cmd = new SqlCommand(query, conn))
            {
                cmd.Parameters.AddWithValue("@Nombre", nombreEntidad);
                cmd.Parameters.AddWithValue("@Estado", estado);
                cmd.Parameters.AddWithValue("@Anio", anio);
                cmd.Parameters.AddWithValue("@Slug", slug);
                cmd. Parameters.AddWithValue("@Descripcion", descripcion);
                cmd.Parameters.AddWithValue("@Usuario", usuario);
                cmd.Parameters.AddWithValue("@FechaInicio", (object)fechaInicio ?? DBNull.Value);
                cmd.Parameters.AddWithValue("@FechaFin", (object)fechaFin ?? DBNull.Value);
                cmd.Parameters.AddWithValue("@DocumentoURL", (object)documentoURL ?? DBNull.Value);
                
                int nuevoId = Convert.ToInt32(cmd.ExecuteScalar());
                
                var response = new
                {
                    success = true,
                    id = nuevoId,
                    nombreEntidad = nombreEntidad,
                    slug = slug,
                    anio = anio,
                    message = "Caso guardado exitosamente"
                };
                
                Response.Write(JsonConvert.SerializeObject(response));
            }
        }
    }
    catch (Exception ex)
    {
        var errorResult = new
        {
            success = false,
            error = ex.Message,
            stackTrace = ex.StackTrace
        };
        
        Response. Write(JsonConvert.SerializeObject(errorResult));
        Response.StatusCode = 500;
    }
}

private string GenerarSlug(string texto)
{
    if (string.IsNullOrEmpty(texto)) return "";
    
    texto = texto.ToLower();
    texto = Regex.Replace(texto, @"[áàäâ]", "a");
    texto = Regex.Replace(texto, @"[éèëê]", "e");
    texto = Regex.Replace(texto, @"[íìïî]", "i");
    texto = Regex.Replace(texto, @"[óòöô]", "o");
    texto = Regex.Replace(texto, @"[úùüû]", "u");
    texto = Regex.Replace(texto, @"[ñ]", "n");
    texto = Regex.Replace(texto, @"[^a-z0-9\s-]", "");
    texto = Regex.Replace(texto, @"\s+", "-");
    texto = Regex.Replace(texto, @"-+", "-");
    return texto.Trim('-');
}
</script>