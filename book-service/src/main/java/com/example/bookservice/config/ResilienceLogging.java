package com.example.bookservice.config;

import io.github.resilience4j.circuitbreaker.CircuitBreaker;
import io.github.resilience4j.circuitbreaker.CircuitBreakerRegistry;
import io.github.resilience4j.retry.Retry;
import io.github.resilience4j.retry.RetryRegistry;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.context.annotation.Configuration;

/**
 * Affiche dans les logs les transitions du CircuitBreaker (CLOSED -> OPEN ...)
 * et les tentatives du Retry, pour les observer pendant le test de charge.
 */
@Configuration
public class ResilienceLogging {

    private static final Logger log = LoggerFactory.getLogger(ResilienceLogging.class);

    public ResilienceLogging(CircuitBreakerRegistry cbRegistry, RetryRegistry retryRegistry) {
        // instances déjà créées + instances créées plus tard
        cbRegistry.getAllCircuitBreakers().forEach(this::attach);
        cbRegistry.getEventPublisher().onEntryAdded(e -> attach(e.getAddedEntry()));

        retryRegistry.getAllRetries().forEach(this::attach);
        retryRegistry.getEventPublisher().onEntryAdded(e -> attach(e.getAddedEntry()));
    }

    private void attach(CircuitBreaker cb) {
        cb.getEventPublisher().onStateTransition(ev ->
                log.warn("[CIRCUIT-BREAKER] '{}' : {}", ev.getCircuitBreakerName(), ev.getStateTransition()));
        cb.getEventPublisher().onCallNotPermitted(ev ->
                log.info("[CIRCUIT-BREAKER] '{}' : appel refusé (circuit OPEN)", ev.getCircuitBreakerName()));
    }

    private void attach(Retry retry) {
        retry.getEventPublisher().onRetry(ev ->
                log.info("[RETRY] '{}' : nouvelle tentative n°{} ({})",
                        ev.getName(), ev.getNumberOfRetryAttempts(),
                        ev.getLastThrowable() == null ? "?" : ev.getLastThrowable().getClass().getSimpleName()));
    }
}
