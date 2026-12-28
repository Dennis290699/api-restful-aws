package com.uce.api.exception;

import com.uce.api.dto.ErrorResponse;
import com.uce.api.provider.InstanceMetadataProvider;
import jakarta.inject.Inject;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;
import jakarta.ws.rs.ext.ExceptionMapper;
import jakarta.ws.rs.ext.Provider;

import java.time.Instant;
import java.util.List;

@Provider
public class GenericExceptionMapper implements ExceptionMapper<Throwable> {

    private final InstanceMetadataProvider instanceMetadataProvider;

    @Inject
    public GenericExceptionMapper(InstanceMetadataProvider instanceMetadataProvider) {
        this.instanceMetadataProvider = instanceMetadataProvider;
    }

    @Override
    public Response toResponse(Throwable exception) {
        ErrorResponse body = ErrorResponse.builder()
                .status(Response.Status.INTERNAL_SERVER_ERROR.getStatusCode())
                .error(Response.Status.INTERNAL_SERVER_ERROR.getReasonPhrase())
                .message("Error interno del servidor")
                .details(List.of())
                .timestamp(Instant.now().toString())
                .instance(instanceMetadataProvider.getInstanceMetadata())
                .build();

        return Response.status(Response.Status.INTERNAL_SERVER_ERROR)
                .type(MediaType.APPLICATION_JSON)
                .entity(body)
                .build();
    }
}
