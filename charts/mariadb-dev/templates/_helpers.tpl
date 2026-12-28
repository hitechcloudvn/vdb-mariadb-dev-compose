{{- define "mariadb-dev.fullname" -}}
{{- printf "%s-%s" .Release.Name .Chart.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "mariadb-dev.labels" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Values.image.tag | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version }}
{{- end -}}

{{- define "mariadb-dev.selector" -}}
app.kubernetes.io/name: {{ .root.Chart.Name }}
app.kubernetes.io/instance: {{ .root.Release.Name }}
app.kubernetes.io/component: {{ .component }}
{{- end -}}

{{- define "mariadb-dev.secretName" -}}
{{ include "mariadb-dev.fullname" . }}-auth
{{- end -}}

{{/* Pod spec shared by primary and replica. Call with dict "root" $ "component" "primary". */}}
{{- define "mariadb-dev.podSpec" -}}
{{- $root := .root -}}
{{- $cfg := index $root.Values .component -}}
securityContext:
  fsGroup: 999
containers:
  - name: mariadb
    image: "{{ $root.Values.image.repository }}:{{ $root.Values.image.tag }}"
    imagePullPolicy: {{ $root.Values.image.pullPolicy }}
    ports:
      - name: mariadb
        containerPort: 3306
    env:
      - name: MARIADB_ROOT_PASSWORD
        valueFrom: { secretKeyRef: { name: {{ include "mariadb-dev.secretName" $root }}, key: root-password } }
      - name: REPL_PASSWORD
        valueFrom: { secretKeyRef: { name: {{ include "mariadb-dev.secretName" $root }}, key: replication-password } }
      {{- if eq .component "primary" }}
      - name: APP_DB
        value: {{ $root.Values.auth.database | quote }}
      - name: APP_USER
        value: {{ $root.Values.auth.username | quote }}
      - name: APP_PASSWORD
        valueFrom: { secretKeyRef: { name: {{ include "mariadb-dev.secretName" $root }}, key: password } }
      {{- else }}
      - name: PRIMARY_HOST
        value: {{ include "mariadb-dev.fullname" $root }}-primary
      {{- end }}
    readinessProbe:
      exec: { command: ["healthcheck.sh", "--connect", "--innodb_initialized"] }
      initialDelaySeconds: 10
      periodSeconds: 5
    livenessProbe:
      exec: { command: ["healthcheck.sh", "--connect"] }
      initialDelaySeconds: 60
      periodSeconds: 15
    resources:
      {{- toYaml $cfg.resources | nindent 6 }}
    volumeMounts:
      - name: data
        mountPath: /var/lib/mysql
      - name: config
        mountPath: /etc/mysql/conf.d/10-vdb.cnf
        subPath: vdb.cnf
      - name: config
        mountPath: /etc/mysql/conf.d/20-role.cnf
        subPath: {{ .component }}.cnf
      - name: config
        mountPath: /docker-entrypoint-initdb.d/10-init.sh
        subPath: init-{{ .component }}.sh
      {{- if $root.Values.tls.existingSecret }}
      - name: certs
        mountPath: /etc/mysql/certs
        readOnly: true
      {{- end }}
volumes:
  - name: config
    configMap:
      name: {{ include "mariadb-dev.fullname" $root }}-config
      defaultMode: 0555
  {{- if $root.Values.tls.existingSecret }}
  - name: certs
    secret:
      secretName: {{ $root.Values.tls.existingSecret }}
      defaultMode: 0444
  {{- end }}
{{- end -}}
