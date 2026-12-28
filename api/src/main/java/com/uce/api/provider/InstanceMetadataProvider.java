package com.uce.api.provider;

import com.uce.api.dto.InstanceMetadata;
import jakarta.enterprise.context.ApplicationScoped;

import java.net.InetAddress;
import java.net.UnknownHostException;

@ApplicationScoped
public class InstanceMetadataProvider {

    public InstanceMetadata getInstanceMetadata() {
        String hostname = resolveHostname();
        String privateIp = resolvePrivateIp();
        return InstanceMetadata.builder()
                .hostname(hostname)
                .privateIp(privateIp)
                .build();
    }

    private String resolveHostname() {
        try {
            String host = InetAddress.getLocalHost().getHostName();
            if (host != null && !host.isBlank()) {
                return host;
            }
        } catch (UnknownHostException ignored) {
            // Fallback a variables de entorno del sistema operativo
        }

        String envHost = System.getenv("HOSTNAME");
        if (envHost != null && !envHost.isBlank()) {
            return envHost;
        }

        String computerName = System.getenv("COMPUTERNAME");
        if (computerName != null && !computerName.isBlank()) {
            return computerName;
        }

        return "unknown-host";
    }

    private String resolvePrivateIp() {
        try {
            String ip = InetAddress.getLocalHost().getHostAddress();
            if (ip != null && !ip.isBlank()) {
                return ip;
            }
        } catch (UnknownHostException ignored) {
            // Fallback seguro
        }
        return "127.0.0.1";
    }
}
