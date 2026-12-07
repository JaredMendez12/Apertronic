package com.apertronic.app.data.models;
public class User {
    private String uid;
    private String name;
    private boolean isEnabled;

    public User() {}
    public User(String uid, String name, boolean isEnabled) {
        this.uid = uid;
        this.name = name;
        this.isEnabled = isEnabled;
    }
    public String getUid() { return uid; }
    public void setUid(String uid) { this.uid = uid; }
    public String getName() { return name; }
    public void setName(String name) { this.name = name; }
    public boolean isEnabled() { return isEnabled; }
    public void setEnabled(boolean enabled) { this.isEnabled = enabled; }
}
