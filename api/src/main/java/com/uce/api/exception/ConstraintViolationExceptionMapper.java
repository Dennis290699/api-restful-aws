package com.uce.api.exception;

import com.uce.api.dto.ErrorResponse;
import com.uce.api.provider.InstanceMetadataProvider;
import jakarta.annotation.Priority;
import jakarta.inject.Inject;
import jakarta.validation.ConstraintViolationException;
import jakarta.ws.rs.Priorities;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;
import jakarta.ws.rs.ext.ExceptionMapper;
import jakarta.ws.rs.ext.Provider;

import java.time.Instant;
import java.util.List;

@Provider
@Priority(Priorities.USER)
public class ConstraintViolationExceptionMapper implements ExceptionMapper<ConstraintViolationException> {

    private final InstanceMetadataProvider instanceMetadataProvider;

    @Inject
    public ConstraintViolationExceptionMapper(InstanceMetadataProvider instanceMetadataProvider) {
        this.instanceMetadataProvider = instanceMetadataProvider;
    }

    @Override
    public Response toResponse(ConstraintViolationException exception) {
        List<String> details = exception.getConstraintViolations()
                .stream()
                .map(v -> v.getPropertyPath() + ": " + v.getMessage())
                .sorted()
                .toList();

        ErrorResponse body = ErrorResponse.builder()
                .status(Response.Status.BAD_REQUEST.getStatusCode())
                .error(Response.Status.BAD_REQUEST.getReasonPhrase())
                .message("Error de validacion en la solicitud")
                .details(details)
                .timestamp(Instant.now().toString())
                .instance(instanceMetadataProvider.getInstanceMetadata())
                .build();

        return Response.status(Response.Status.BAD_REQUEST)
                .type(MediaType.APPLICATION_JSON)
                .entity(body)
                .build();
    }
}
