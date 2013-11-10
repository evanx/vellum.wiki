/*
 * Source https://code.google.com/p/vellum by @evanxsummers
 * 
 */
package bizstat.server;

import vellum.config.ConfigMap;

/**
 *
 * @author evan.summers
 */
public class AbstractConfig {
    protected ConfigMap properties;

    public AbstractConfig(ConfigMap properties) {
        this.properties = properties;
    }
        
}
