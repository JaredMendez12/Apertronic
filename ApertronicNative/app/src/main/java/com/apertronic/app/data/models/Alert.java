package com.apertronic.app.data.models;
public class Alert {
    private String mensaje;
    private String status;

    public Alert() {}
    public String getMensaje() { return mensaje; }
    public void setMensaje(String mensaje) { this.mensaje = mensaje; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
}
