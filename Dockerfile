ARG TARGETPLATFORM

FROM --platform=$TARGETPLATFORM docker.io/library/bash
COPY main.sh /main.sh
CMD ["/bin/sh", "-c", "cp /main.sh /host/opt/cni/bin/cnitoris"] 
