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
public class ProductoNotFoundExceptionMapper implements ExceptionMapper<ProductoNotFoundException> {

    private final InstanceMetadataProvider instanceMetadataProvider;

    @Inject
    public ProductoNotFoundExceptionMapper(InstanceMetadataProvider instanceMetadataProvider) {
        this.instanceMetadataProvider = instanceMetadataProvider;
    }

    @Override
    public Response toResponse(ProductoNotFoundException exception) {
        ErrorResponse body = ErrorResponse.builder()
                .status(Response.Status.NOT_FOUND.getStatusCode())
                .error(Response.Status.NOT_FOUND.getReasonPhrase())
                .message(exception.getMessage())
                .details(List.of())
                .timestamp(Instant.now().toString())
                .instance(instanceMetadataProvider.getInstanceMetadata())
                .build();

        return Response.status(Response.Status.NOT_FOUND)
                .type(MediaType.APPLICATION_JSON)
                .entity(body)
                .build();
    }
}
