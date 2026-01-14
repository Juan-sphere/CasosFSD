<%@ WebHandler Language="C#" Class="CasosAPI" %>

using System;
using System.Web;
using System. Data.SqlClient;
using Newtonsoft.Json;
using System.IO;
using System.Text;
using System.Collections.Generic;
using System.Text.RegularExpressions;

public class CasosAPI : IHttpHandler
{
    public void ProcessRequest(HttpContext context)
    {
        context.Response.ContentType = "application/json";
        context.Response.AddHeader("Access-Control-Allow-Origin", "*");
        context.Response.AddHeader("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS");
        context.Response.AddHeader("Access-Control-Allow-Headers", "Content-Type");
        
        if (context.Request.HttpMethod == "OPTIONS")
        {
            context.Response.StatusCode = 200;
            return;
        }
        
        string action = context.Request.QueryString["action"] ?? "";
        
        try
        {
            switch (action. ToLower())
            {
                case "listar":
                    ListarCasos(context);
                    break;
                    
                case "obtener": 
                    ObtenerCaso(context);
                    break;
                    
                case "guardar":
                    GuardarCaso(context);
                    break;
                    
                case "eliminar":
                    EliminarCaso(context);
                    break;
                    
                default:
                    context. Response.Write(JsonConvert.SerializeObject(new
                    {
                        success = false,
                        error = "Accion no valida.  Use: listar, obtener, guardar, eliminar"
                    }));
                    break;
            }
        }
        catch (Exception ex)
        {
            context.Response.StatusCode = 500;
            context.Response.Write(JsonConvert.SerializeObject(new
            {
                success = false,
                error = ex.Message,
                stackTrace = ex.StackTrace
            }));
        }
    }
    
    private void ListarCasos(HttpContext context)
    {
        string connStr = "Server=localhost\\SQLEXPRESS;Database=FSD_DB;Integrated Security=True;TrustServerCertificate=True;";
        var casos = new List<object>();
        
        using (SqlConnection conn = new SqlConnection(connStr))
        {
            conn.Open();
            
            string query = @"
                SELECT 
                    ID, NombreEntidad, Estado, Anio, Slug,
                    CONVERT(varchar, FechaInicio, 23) as FechaInicio,
                    CONVERT(varchar, FechaFin, 23) as FechaFin,
                    CASE 
                        WHEN LEN(Descripcion) > 100 THEN LEFT(Descripcion, 100) + '...'
                        ELSE Descripcion 
                    END as DescripcionCorta,
                    DocumentoURL,
                    CONVERT(varchar, FechaCreacion, 120) as FechaCreacion
                FROM FSD_Casos 
                WHERE Activo = 1 
                ORDER BY Anio DESC, NombreEntidad ASC";
            
            using (SqlCommand cmd = new SqlCommand(query, conn))
            using (SqlDataReader reader = cmd. ExecuteReader())
            {
                while (reader.Read())
                {
                    casos.Add(new
                    {
                        id = reader["ID"],
                        nombreEntidad = reader["NombreEntidad"],
                        estado = reader["Estado"],
                        anio = reader["Anio"] is DBNull ? null : reader["Anio"],
                        slug = reader["Slug"] is DBNull ? "" : reader["Slug"]. ToString(),
                        fechaInicio = reader["FechaInicio"] is DBNull ? "" : reader["FechaInicio"].ToString(),
                        fechaFin = reader["FechaFin"] is DBNull ? "" : reader["FechaFin"].ToString(),
                        descripcionCorta = reader["DescripcionCorta"] is DBNull ?  "" : reader["DescripcionCorta"].ToString(),
                        documentoURL = reader["DocumentoURL"] is DBNull ? "" : reader["DocumentoURL"].ToString(),
                        fechaCreacion = reader["FechaCreacion"] is DBNull ? "" : reader["FechaCreacion"].ToString()
                    });
                }
            }
        }
        
        context. Response.Write(JsonConvert. SerializeObject(new
        {
            success = true,
            data = casos,
            count = casos.Count,
            timestamp = DateTime.Now.ToString("yyyy-MM-dd HH: mm:ss")
        }));
    }
    
    private void ObtenerCaso(HttpContext context)
    {
        string idStr = context.Request.QueryString["id"];
        
        if (string.IsNullOrEmpty(idStr))
        {
            throw new Exception("ID es requerido");
        }
        
        int id = Convert.ToInt32(idStr);
        string connStr = "Server=localhost\\SQLEXPRESS;Database=FSD_DB;Integrated Security=True;TrustServerCertificate=True;";
        
        using (SqlConnection conn = new SqlConnection(connStr))
        {
            conn.Open();
            
            string query = @"
                SELECT 
                    ID, NombreEntidad, Estado, Anio, Slug,
                    CONVERT(varchar, FechaInicio, 23) as FechaInicio,
                    CONVERT(varchar, FechaFin, 23) as FechaFin,
                    Descripcion, DocumentoURL,
                    CONVERT(varchar, FechaCreacion, 120) as FechaCreacion,
                    UsuarioCreacion
                FROM FSD_Casos 
                WHERE ID = @ID AND Activo = 1";
            
            using (SqlCommand cmd = new SqlCommand(query, conn))
            {
                cmd.Parameters.AddWithValue("@ID", id);
                
                using (SqlDataReader reader = cmd.ExecuteReader())
                {
                    if (reader.Read())
                    {
                        var caso = new
                        {
                            id = reader["ID"],
                            nombreEntidad = reader["NombreEntidad"],
                            estado = reader["Estado"],
                            anio = reader["Anio"] is DBNull ?  null : reader["Anio"],
                            slug = reader["Slug"] is DBNull ? "" :  reader["Slug"].ToString(),
                            fechaInicio = reader["FechaInicio"] is DBNull ? "" : reader["FechaInicio"].ToString(),
                            fechaFin = reader["FechaFin"] is DBNull ? "" : reader["FechaFin"].ToString(),
                            descripcion = reader["Descripcion"] is DBNull ? "" : reader["Descripcion"].ToString(),
                            documentoURL = reader["DocumentoURL"] is DBNull ? "" :  reader["DocumentoURL"].ToString(),
                            fechaCreacion = reader["FechaCreacion"] is DBNull ? "" : reader["FechaCreacion"].ToString(),
                            usuarioCreacion = reader["UsuarioCreacion"] is DBNull ? "" : reader["UsuarioCreacion"].ToString()
                        };
                        
                        context.Response.Write(JsonConvert.SerializeObject(new
                        {
                            success = true,
                            data = caso
                        }));
                    }
                    else
                    {
                        throw new Exception("Caso con ID " + id + " no encontrado");
                    }
                }
            }
        }
    }
    
    private void GuardarCaso(HttpContext context)
    {
        string json;
        using (StreamReader reader = new StreamReader(context. Request. InputStream, Encoding.UTF8))
        {
            json = reader.ReadToEnd();
        }
        
        if (string.IsNullOrEmpty(json))
        {
            throw new Exception("No se recibieron datos");
        }
        
        var data = JsonConvert.DeserializeObject<Dictionary<string, object>>(json);
        
        int?  id = null;
        if (data.ContainsKey("id") && data["id"] != null)
        {
            id = Convert.ToInt32(data["id"]);
        }
        
        string nombreEntidad = "";
        if (data.ContainsKey("nombreEntidad") && data["nombreEntidad"] != null)
        {
            nombreEntidad = data["nombreEntidad"]. ToString();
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
        if (data. ContainsKey("usuarioCreacion") && data["usuarioCreacion"] != null)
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
            
            if (id.HasValue && id.Value > 0)
            {
                string query = @"
                    UPDATE FSD_Casos SET
                        NombreEntidad = @Nombre,
                        Estado = @Estado,
                        Anio = @Anio,
                        Slug = @Slug,
                        FechaInicio = @FechaInicio,
                        FechaFin = @FechaFin,
                        Descripcion = @Descripcion,
                        DocumentoURL = @DocumentoURL,
                        FechaModificacion = GETDATE(),
                        UsuarioModificacion = @Usuario
                    WHERE ID = @ID";
                
                using (SqlCommand cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@ID", id.Value);
                    cmd.Parameters.AddWithValue("@Nombre", nombreEntidad);
                    cmd.Parameters.AddWithValue("@Estado", estado);
                    cmd.Parameters.AddWithValue("@Anio", anio);
                    cmd. Parameters.AddWithValue("@Slug", slug);
                    cmd.Parameters.AddWithValue("@Descripcion", descripcion);
                    cmd.Parameters.AddWithValue("@Usuario", usuario);
                    cmd. Parameters.AddWithValue("@FechaInicio", (object)fechaInicio ?? DBNull.Value);
                    cmd.Parameters.AddWithValue("@FechaFin", (object)fechaFin ?? DBNull.Value);
                    cmd. Parameters.AddWithValue("@DocumentoURL", (object)documentoURL ?? DBNull.Value);
                    
                    cmd.ExecuteNonQuery();
                }
                
                context.Response.Write(JsonConvert.SerializeObject(new
                {
                    success = true,
                    id = id.Value,
                    nombreEntidad = nombreEntidad,
                    slug = slug,
                    anio = anio,
                    message = "Caso actualizado exitosamente"
                }));
            }
            else
            {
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
                    cmd.Parameters. AddWithValue("@Estado", estado);
                    cmd.Parameters. AddWithValue("@Anio", anio);
                    cmd.Parameters.AddWithValue("@Slug", slug);
                    cmd.Parameters.AddWithValue("@Descripcion", descripcion);
                    cmd.Parameters.AddWithValue("@Usuario", usuario);
                    cmd. Parameters.AddWithValue("@FechaInicio", (object)fechaInicio ?? DBNull. Value);
                    cmd.Parameters.AddWithValue("@FechaFin", (object)fechaFin ?? DBNull.Value);
                    cmd.Parameters. AddWithValue("@DocumentoURL", (object)documentoURL ?? DBNull.Value);
                    
                    int nuevoId = Convert.ToInt32(cmd.ExecuteScalar());
                    
                    context.Response.Write(JsonConvert.SerializeObject(new
                    {
                        success = true,
                        id = nuevoId,
                        nombreEntidad = nombreEntidad,
                        slug = slug,
                        anio = anio,
                        message = "Caso guardado exitosamente"
                    }));
                }
            }
        }
    }
    
    private void EliminarCaso(HttpContext context)
    {
        string idStr = context.Request.QueryString["id"];
        
        if (string.IsNullOrEmpty(idStr))
        {
            throw new Exception("ID es requerido");
        }
        
        int id = Convert.ToInt32(idStr);
        string connStr = "Server=localhost\\SQLEXPRESS;Database=FSD_DB;Integrated Security=True;TrustServerCertificate=True;";
        
        using (SqlConnection conn = new SqlConnection(connStr))
        {
            conn.Open();
            
            string query = @"
                UPDATE FSD_Casos 
                SET Activo = 0,
                    FechaModificacion = GETDATE(),
                    UsuarioModificacion = 'sistema'
                WHERE ID = @ID";
            
            using (SqlCommand cmd = new SqlCommand(query, conn))
            {
                cmd.Parameters.AddWithValue("@ID", id);
                int affected = cmd.ExecuteNonQuery();
                
                if (affected > 0)
                {
                    context.Response.Write(JsonConvert.SerializeObject(new
                    {
                        success = true,
                        message = "Caso " + id + " eliminado exitosamente"
                    }));
                }
                else
                {
                    throw new Exception("Caso con ID " + id + " no encontrado");
                }
            }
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
        texto = Regex. Replace(texto, @"[^a-z0-9\s-]", "");
        texto = Regex.Replace(texto, @"\s+", "-");
        texto = Regex.Replace(texto, @"-+", "-");
        return texto.Trim('-');
    }
    
    public bool IsReusable
    {
        get { return false; }
    }
}