<%@ Page Language="C#" %>
<%@ Import Namespace="System.Data.SqlClient" %>
<%@ Import Namespace="System.Web.Script.Serialization" %>
<%@ Import Namespace="System.Collections.Generic" %>

<script runat="server">
protected void Page_Load(object sender, EventArgs e)
{
    Response.ContentType = "application/json";
    Response.AppendHeader("Access-Control-Allow-Origin", "*");
    
    try
    {
        var casos = new List<Dictionary<string, object>>();
            string connStr = "Server=localhost\\SQLEXPRESS;Database=FSD_DB;Integrated Security=True;TrustServerCertificate=True;";
        
        using (SqlConnection conn = new SqlConnection(connStr))
        {
            conn.Open();
            
            string query = "SELECT ID, NombreEntidad, Estado, Anio, Slug FROM FSD_Casos WHERE Activo = 1 ORDER BY Anio DESC";
            
            using (SqlCommand cmd = new SqlCommand(query, conn))
            using (SqlDataReader reader = cmd. ExecuteReader())
            {
                while (reader.Read())
                {
                    casos.Add(new Dictionary<string, object>
                    {
                        { "id", reader["ID"] },
                        { "nombreEntidad", reader["NombreEntidad"] },
                        { "estado", reader["Estado"] },
                        { "anio", reader["Anio"] is DBNull ? null : reader["Anio"] },
                        { "slug", reader["Slug"] is DBNull ? "" : reader["Slug"]. ToString() },
                        { "fechaInicio", "" },
                        { "fechaFin", "" },
                        { "descripcionCorta", "" }
                    });
                }
            }
        }
        
        var result = new Dictionary<string, object>
        {
            { "success", true },
            { "data", casos },
            { "count", casos.Count }
        };
        
        Response.Write(new JavaScriptSerializer().Serialize(result));
    }
    catch (Exception ex)
    {
        Response.Write("{\"success\":false,\"error\": \"" + ex.Message. Replace("\"", "'") + "\"}");
    }
}
</script>