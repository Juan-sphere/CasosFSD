<%@ Page Language="C#" %>
<%@ Import Namespace="System.Data" %>
<%@ Import Namespace="System.Data.SqlClient" %>
<%@ Import Namespace="Newtonsoft.Json" %>
<%@ Import Namespace="System. Collections.Generic" %>

<script runat="server">
protected void Page_Load(object sender, EventArgs e)
{
    Response.ContentType = "application/json; charset=utf-8";
    Response.AppendHeader("Access-Control-Allow-Origin", "*");
    Response.AppendHeader("Cache-Control", "no-cache");
    
    try
    {
        string connStr = "Server=localhost\\SQLEXPRESS;Database=FSD_DB;User Id=DNNSQLUser;Password=@rX.2036;TrustServerCertificate=True;";
        
        var depositos = new List<object>();
        
        using (SqlConnection conn = new SqlConnection(connStr))
        {
            conn.Open();
            
            string query = @"
                SELECT 
                    NombreEntidad AS Nombre,
                    Slug
                FROM FSD_Casos 
                WHERE Activo = 1 
                ORDER BY NombreEntidad ASC";
            
            using (SqlCommand cmd = new SqlCommand(query, conn))
            using (SqlDataReader reader = cmd. ExecuteReader())
            {
                while (reader.Read())
                {
                    string nombre = reader["Nombre"] != DBNull.Value ? reader["Nombre"].ToString() : "Sin nombre";
                    string slug = reader["Slug"] != DBNull.Value ? reader["Slug"].ToString() : "#";
                    
                    if (slug != "#" && !slug. StartsWith("/"))
                    {
                        slug = "/" + slug;
                    }
                    
                    depositos.Add(new {
                        Nombre = nombre,
                        Slug = slug
                    });
                }
            }
        }
        
        var result = new {
            success = true,
            data = depositos,
            count = depositos.Count,
            timestamp = DateTime.Now.ToString("dd/MM/yyyy HH:mm:ss"),
            message = "Datos cargados desde FSD_DB"
        };
        
        Response.Write(JsonConvert.SerializeObject(result));
    }
    catch (Exception ex)
    {
        Response.StatusCode = 500;
        var errorResult = new {
            success = false,
            error = ex.Message
        };
        
        Response. Write(JsonConvert.SerializeObject(errorResult));
    }
}
</script>