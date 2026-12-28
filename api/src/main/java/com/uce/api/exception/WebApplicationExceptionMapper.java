package com.uce.api.exception;

import com.uce.api.dto.ErrorResponse;
import com.uce.api.provider.InstanceMetadataProvider;
import jakarta.inject.Inject;
import jakarta.ws.rs.WebApplicationException;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;
import jakarta.ws.rs.ext.ExceptionMapper;
import jakarta.ws.rs.ext.Provider;

import java.time.Instant;
import java.util.List;

@Provider
public class WebApplicationExceptionMapper implements ExceptionMapper<WebApplicationException> {

    private final InstanceMetadataProvider instanceMetadataProvider;

    @Inject
    public WebApplicationExceptionMapper(InstanceMetadataProvider instanceMetadataProvider) {
        this.instanceMetadataProvider = instanceMetadataProvider;
    }

    @Override
    public Response toResponse(WebApplicationException exception) {
        int statusCode = exception.getResponse() != null
                ? exception.getResponse().getStatus()
                : Response.Status.INTERNAL_SERVER_ERROR.getStatusCode();
        Response.Status status = Response.Status.fromStatusCode(statusCode);
        String reason = status != null ? status.getReasonPhrase() : "HTTP Error " + statusCode;

        ErrorResponse body = ErrorResponse.builder()
                .status(statusCode)
                .error(reason)
                .message(exception.getMessage() != null ? exception.getMessage() : reason)
                .details(List.of())
                .timestamp(Instant.now().toString())
                .instance(instanceMetadataProvider.getInstanceMetadata())
                .build();

        return Response.status(statusCode)
                .type(MediaType.APPLICATION_JSON)
                .entity(body)
                .build();
    }
}
