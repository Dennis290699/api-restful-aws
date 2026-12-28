package com.uce.api.filter;

import com.uce.api.dto.InstanceMetadata;
import com.uce.api.provider.InstanceMetadataProvider;
import jakarta.enterprise.context.ApplicationScoped;
import jakarta.inject.Inject;
import jakarta.ws.rs.container.ContainerRequestContext;
import jakarta.ws.rs.container.ContainerResponseContext;
import jakarta.ws.rs.container.ContainerResponseFilter;
import jakarta.ws.rs.ext.Provider;

@Provider
@ApplicationScoped
public class InstanceHeaderResponseFilter implements ContainerResponseFilter {

    public static final String HEADER_INSTANCE_HOSTNAME = "X-Instance-Hostname";
    public static final String HEADER_INSTANCE_IP = "X-Instance-IP";

    private final InstanceMetadataProvider instanceMetadataProvider;

    @Inject
    public InstanceHeaderResponseFilter(InstanceMetadataProvider instanceMetadataProvider) {
        this.instanceMetadataProvider = instanceMetadataProvider;
    }

    @Override
    public void filter(ContainerRequestContext requestContext, ContainerResponseContext responseContext) {
        InstanceMetadata metadata = instanceMetadataProvider.getInstanceMetadata();
        responseContext.getHeaders().putSingle(HEADER_INSTANCE_HOSTNAME, metadata.getHostname());
        responseContext.getHeaders().putSingle(HEADER_INSTANCE_IP, metadata.getPrivateIp());
    }
}
