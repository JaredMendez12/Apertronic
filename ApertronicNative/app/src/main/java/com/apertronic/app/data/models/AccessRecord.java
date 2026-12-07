package com.apertronic.app.data.models;
public class AccessRecord {
    private String userName;
    private String timestamp;
    private String method;

    public AccessRecord() {}
    public AccessRecord(String userName, String timestamp, String method) {
        this.userName = userName;
        this.timestamp = timestamp;
        this.method = method;
    }
    public String getUserName() { return userName; }
    public String getTimestamp() { return timestamp; }
    public String getMethod() { return method; }
}
