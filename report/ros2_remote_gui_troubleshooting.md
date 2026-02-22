# ROS2 + Docker + noVNC + SSH 터널 트러블슈팅 정리

## 환경

- Host: Ubuntu 24.04
- Container: osrf/ros:humble-desktop
- GUI: XFCE + TigerVNC + noVNC
- 접속: Windows 10 + SSH Port Forwarding
- 목적: 서버 컨테이너에서 turtlesim GUI를 로컬 브라우저로 보기

---

# 1. 전체 구조 이해

```
[Docker Container]
    └── VNC Server (5901)
    └── noVNC WebSocket (6080)

[Ubuntu Server]
    └── 0.0.0.0:6080 -> container:6080

[Windows Local PC]
    ssh -L 로 포트 포워딩
    localhost:6080 -> server:6080
```

---

# 2. 발생한 문제 순서

## 문제 1: tigervncpasswd not found

### 원인
VNC 비밀번호 설정에 필요한 바이너리가 설치되지 않음.

### 해결
Dockerfile에 추가:

```dockerfile
tigervnc-standalone-server
tigervnc-common
tigervnc-tools
```

---

## 문제 2: getpassword error: Inappropriate ioctl for device

### 원인
docker-compose는 비대화형 환경.
vncserver가 tty 입력으로 비밀번호를 요구해서 실패.

### 잘못된 방식

```bash
printf "pw" | vncpasswd
vncserver :1
```

→ 프롬프트 기반이라 실패.

### 해결 방법: PasswordFile 방식

```bash
printf "%s" "$VNC_PW" | vncpasswd -f > ~/.vnc/passwd
vncserver :1 -PasswordFile ~/.vnc/passwd
```

→ 비대화형 환경에서도 정상 동작.

---

## 문제 3: xstartup exited too early (<3 seconds)

### 원인
XFCE가 DBus 세션 없이 실행되어 즉시 종료.

### 기존 xstartup (문제)

```sh
startxfce4 &
```

### 해결

```sh
exec dbus-launch --exit-with-session startxfce4
```

또는 runtime dir 설정:

```bash
export XDG_RUNTIME_DIR=/tmp/runtime-root
mkdir -p $XDG_RUNTIME_DIR
chmod 700 $XDG_RUNTIME_DIR
```

---

## 문제 4: 브라우저에서 아무 반응 없음 (SYN_SENT)

### 증상

Windows netstat:

```
127.0.0.1:6080 LISTENING
127.0.0.1 -> 127.0.0.1:6080 SYN_SENT
```

### 원인

SSH 포워딩 대상이 잘못됨.

기존:

```bash
ssh -L 6080:localhost:6080 user@server
```

→ 서버의 127.0.0.1:6080 으로 연결

하지만 Docker는 다음에 바인딩됨:

```
0.0.0.0:6080
```

즉 실제 접근 대상은 서버 IP.

### 해결

```bash
ssh -L 6080:192.168.14.199:6080 ailab@192.168.14.199
```

SSH 포워딩 문법:

```
-L [로컬포트]:[원격목적지IP]:[원격목적지포트]
```

---

# 3. 최종 정상 동작 확인 체크리스트

### 서버

```
docker ps
ss -tulpn | grep 6080
```

정상:
```
0.0.0.0:6080->6080/tcp
```

---

### Windows

```
netstat -ano | findstr 6080
```

정상:
```
127.0.0.1:6080 LISTENING
```

---

### 브라우저

```
http://localhost:6080/vnc.html
```

비밀번호:
```
ros2
```

---

# 4. 배운 핵심 개념

1. Docker GUI는 VNC → noVNC → WebSocket 구조
2. docker-compose는 비대화형이므로 PasswordFile 필수
3. XFCE는 DBus 세션 없이 실행하면 죽는다
4. SSH -L은 반드시 "실제 서버 IP" 기준으로 포워딩해야 할 수 있다
5. SYN_SENT는 네트워크 경로 문제

---

# 5. 결론

이번 이슈는 ROS 문제가 아니라:

- Linux Desktop 세션 구조
- VNC 인증 방식
- Docker 포트 바인딩
- SSH 포트포워딩

4가지가 겹친 네트워크/세션 문제였다.

환경이 복합적일수록:

1. 컨테이너 포트 확인
2. 서버 포트 확인
3. 로컬 포트 확인
4. SSH 목적지 확인

순서로 점검한다.
